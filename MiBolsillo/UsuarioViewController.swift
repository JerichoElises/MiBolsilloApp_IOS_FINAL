

import UIKit
import CoreData
import FirebaseAuth

class UsuarioViewController: UIViewController,
                         UIImagePickerControllerDelegate,
                         UINavigationControllerDelegate {

    
    @IBOutlet weak var editarUsuario: UITextField!
    @IBOutlet weak var editarContrasena: UITextField!
    @IBOutlet weak var editarFoto: UIImageView!
    
    // MARK: - Variables
        var usuarioActual: Usuario?

        // MARK: - Lifecycle
        override func viewDidLoad() {
            super.viewDidLoad()
            configurarUI()
            cargarUsuario()
            navigationItem.leftBarButtonItem = nil
            navigationItem.hidesBackButton = true
        }

        func configurarUI() {
            editarFoto.isUserInteractionEnabled = true
            let tap = UITapGestureRecognizer(
                target: self,
                action: #selector(seleccionarFoto)
            )
            editarFoto.addGestureRecognizer(tap)
           
        }

        // MARK: - Alertas
        func alerta(_ titulo: String, _ mensaje: String) {
            let alert = UIAlertController(
                title: titulo,
                message: mensaje,
                preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
        }

        // MARK: - Guardar Cambios
        @IBAction func guardarCambiosTapped(_ sender: UIButton) {
            guard let usuario = usuarioActual else { return }

            usuario.usuario = editarUsuario.text

            if let imagen = editarFoto.image,
               let data = imagen.jpegData(compressionQuality: 0.8) {
                usuario.fotoPerfil = data
            }

            do {
                try ControladorPersistencia.conexionBD.save()
                alerta("Éxito", "Datos actualizados correctamente")
            } catch {
                alerta("Error", "No se pudieron guardar los cambios")
            }
        }

        // MARK: - Cerrar Sesión
        @IBAction func cerrarSesion(_ sender: UIButton) {
            do {
                try Auth.auth().signOut()
            } catch {
                print("Error al cerrar sesión")
            }

            UserDefaults.standard.removeObject(forKey: "uidUsuario")

            let storyboard = UIStoryboard(name: "Main", bundle: nil)
            let loginNav = storyboard.instantiateViewController(withIdentifier: "loginentrada")

            view.window?.rootViewController = loginNav
            view.window?.makeKeyAndVisible()
        }

        // MARK: - Cargar Usuario
        func cargarUsuario() {

            guard let uid = UserDefaults.standard.string(forKey: "uidUsuario") else {
                alerta("Error", "No hay sesión activa")
                return
            }

            let contexto = ControladorPersistencia.conexionBD
            let request: NSFetchRequest<Usuario> = Usuario.fetchRequest()
            request.predicate = NSPredicate(format: "uidFirebase == %@", uid)

            do {
                usuarioActual = try contexto.fetch(request).first
                editarUsuario.text = usuarioActual?.usuario

                if let data = usuarioActual?.fotoPerfil {
                    editarFoto.image = UIImage(data: data)
                } else {
                    editarFoto.image = UIImage(named: "perfilDefault")
                }

            } catch {
                alerta("Error", "No se pudo cargar el usuario")
            }
        }

        // MARK: - Imagen
        @objc func seleccionarFoto() {
            let picker = UIImagePickerController()
            picker.sourceType = .photoLibrary
            picker.allowsEditing = true
            picker.delegate = self
            present(picker, animated: true)
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]
        ) {
            if let imagen = info[.editedImage] as? UIImage {
                editarFoto.image = imagen
            } else if let imagen = info[.originalImage] as? UIImage {
                editarFoto.image = imagen
            }
            dismiss(animated: true)
        }
    }
