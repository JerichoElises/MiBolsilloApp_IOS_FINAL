

import UIKit
import CoreData
import FirebaseAuth

class LoginViewController: UIViewController {
       
    
    @IBOutlet weak var lblUsuario: UILabel!
    @IBOutlet weak var lblContrasena: UILabel!
    @IBOutlet weak var txtUsuario: UITextField!
    @IBOutlet weak var txtContrasena: UITextField!
            
    override func viewDidLoad() {
            super.viewDidLoad()
            txtContrasena.isSecureTextEntry = true
            txtContrasena.textContentType = .password
        }
    //MARK: - Funcion del boton
        @IBAction func buttonIniciarSesion(_ sender: UIButton) {

    //MARK: Validacion de campos
            guard let correo = txtUsuario.text?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !correo.isEmpty else {
                alerta("Error", "Completa el usuario")
                return
            }

            guard let contrasena = txtContrasena.text,
                  contrasena.count >= 6 else {
                alerta("Error", "Contraseña inválida")
                return
            }
            //MARK: - Inicio de sesion Firebase

            Auth.auth().signIn(withEmail: correo, password: contrasena) { [weak self] result, error in
                guard let self = self else { return }

                if let error = error {
                    self.alerta("Error", error.localizedDescription)
                    return
                }

                guard let usuarioFireBase = result?.user else {
                    self.alerta("Error", "No se pudo obtener el usuario")
                    return
                }
                // Guardar UID del usuario en UserDefaults
                
                UserDefaults.standard.set(usuarioFireBase.uid, forKey: "uidUsuario")
                // Crear usuario local en Core Data si no existe
                self.crearUsuarioLocal(usuarioFireBase)
                self.performSegue(withIdentifier: "goInicio", sender: self)
                self.limpiarLogin()
            }
        }

    //MARK: - Funcion
        func crearUsuarioLocal(_ firebaseUser: User) {
            let bd = ControladorPersistencia.conexionBD
            let solicitud: NSFetchRequest<Usuario> = Usuario.fetchRequest()
            solicitud.predicate = NSPredicate(format: "uidFirebase == %@", firebaseUser.uid)

            if let _ = try? bd.fetch(solicitud).first {
                return
            }
            // Crear usuario nuevo en Core Data
            let nuevo = Usuario(context: bd)
            nuevo.uidFirebase = firebaseUser.uid
            nuevo.usuario = firebaseUser.email
            nuevo.nombre = firebaseUser.email?.components(separatedBy: "@").first

            do {
                try bd.save()
            } catch {
                print("Error guardando usuario local")
            }
        }

        func alerta(_ titulo: String, _ mensaje: String) {
            let alerta = UIAlertController(title: titulo, message: mensaje, preferredStyle: .alert)
            alerta.addAction(UIAlertAction(title: "OK", style: .default))
            present(alerta, animated: true)
        }

        func limpiarLogin() {
            txtUsuario.text = ""
            txtContrasena.text = ""
        }
    }
