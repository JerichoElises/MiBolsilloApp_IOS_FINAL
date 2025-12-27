

import UIKit
import Firebase
import FirebaseAuth
import CoreData

class RegistroViewController: UIViewController,UIImagePickerControllerDelegate, UINavigationControllerDelegate{

    @IBOutlet weak var lblApellidos: UILabel!
    @IBOutlet weak var lblContrasena: UILabel!
    @IBOutlet weak var lblUsuario: UILabel!
    @IBOutlet weak var lblFechaNacimiento: UILabel!
    @IBOutlet weak var lblNombre: UILabel!
    @IBOutlet weak var txtApellidos: UITextField!
    @IBOutlet weak var txtNombre: UITextField!
    @IBOutlet weak var txtContrasena: UITextField!
    @IBOutlet weak var txtUsuario: UITextField!
    @IBOutlet weak var fotoPerfil: UIImageView!
    @IBOutlet weak var pickerFecha: UIDatePicker!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        txtContrasena.isSecureTextEntry = true
        txtContrasena.textContentType = .password

        fotoPerfil.isUserInteractionEnabled = true
        let tap = UITapGestureRecognizer(target: self, action: #selector(seleccionarFoto))
        fotoPerfil.addGestureRecognizer(tap)
    }


    @IBAction func buttonRegistrar(_ sender: UIButton) {

        guard let nombre = txtNombre.text, !nombre.isEmpty else {
            alerta(titulo: "Error", mensaje: "Ingresa el nombre")
            return
        }

        guard let apellido = txtApellidos.text, !apellido.isEmpty else {
            alerta(titulo: "Error", mensaje: "Ingresa el apellido")
            return
        }

        guard let email = txtUsuario.text, email.contains("@") else {
            alerta(titulo: "Error", mensaje: "Ingresa un email válido")
            return
        }

        guard let password = txtContrasena.text, password.count >= 6 else {
            alerta(titulo: "Error", mensaje: "La contraseña debe tener mínimo 6 caracteres")
            return
        }

        guard esMayorDe18(fechaNacimiento: pickerFecha.date) else {
            alerta(titulo: "Error", mensaje: "Debes ser mayor de 18 años")
            return
        }

        Auth.auth().createUser(withEmail: email, password: password) { [weak self] result, error in
            guard let self = self else { return }

            if let error = error {
                self.alerta(titulo: "Error", mensaje: error.localizedDescription)
                return
            }

            guard let user = result?.user else {
                self.alerta(titulo: "Error", mensaje: "No se pudo obtener el usuario")
                return
            }

            // 🔐 UID FIREBASE
            let uid = user.uid
            UserDefaults.standard.set(uid, forKey: "uidUsuario")

            // 💾 GUARDAR EN CORE DATA
            let contexto = ControladorPersistencia.conexionBD
            let nuevoUsuario = Usuario(context: contexto)

            nuevoUsuario.uidFirebase = uid
            nuevoUsuario.nombre = nombre
            nuevoUsuario.apellido = apellido
            nuevoUsuario.usuario = email
            nuevoUsuario.contrasena = password
            nuevoUsuario.fechaNacimiento = self.pickerFecha.date

            if let imagen = self.fotoPerfil.image,
               let data = imagen.jpegData(compressionQuality: 0.8) {
                nuevoUsuario.fotoPerfil = data
            }

            do {
                try contexto.save()
                self.alertaConSegue(
                    titulo: "Éxito",
                    mensaje: "Usuario registrado correctamente"
                )
            } catch {
                self.alerta(titulo: "Error", mensaje: "No se pudo guardar el usuario")
            }
        }
    }
    
    @objc func seleccionarFoto() {
        let picker = UIImagePickerController()
        picker.sourceType = .photoLibrary
        picker.allowsEditing = true
        picker.delegate = self
        present(picker, animated: true)
    }

    func imagePickerController(_ picker: UIImagePickerController,
                               didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {

        if let imagen = info[.editedImage] as? UIImage {
            fotoPerfil.image = imagen
        } else if let imagen = info[.originalImage] as? UIImage {
            fotoPerfil.image = imagen
        }
        dismiss(animated: true)
    }


       // MARK: - Funciones auxiliares
       func alerta(titulo: String, mensaje: String){
           let alert = UIAlertController(title: titulo, message: mensaje, preferredStyle: .alert)
           alert.addAction(UIAlertAction(title: "OK", style: .default))
           present(alert, animated: true)
       }

    
       func alertaConSegue(titulo: String, mensaje: String){
           let alert = UIAlertController(title: titulo, message: mensaje, preferredStyle: .alert)
           alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
               // Segue a la pantalla principal o login
               self.performSegue(withIdentifier: "segueRegistro", sender: self)
               self.limpiarRegistro()
           })
           present(alert, animated: true)
       }

    
       func esMayorDe18(fechaNacimiento: Date) -> Bool {
           let calendario = Calendar.current
           guard let fechaLimite = calendario.date(byAdding: .year, value: -18, to: Date()) else {
               return false
           }
           return fechaNacimiento <= fechaLimite
       }

    
       func limpiarRegistro() {
           txtNombre.text = ""
           txtApellidos.text = ""
           txtUsuario.text = ""
           txtContrasena.text = ""
           pickerFecha.date = Date()
       }
   }
