

import CoreData
import UIKit

class ControladorPersistencia {

    static var conexionBD: NSManagedObjectContext {
        let appDelegate = UIApplication.shared.delegate as! AppDelegate
        return appDelegate.persistentContainer.viewContext
    }

    static func usuarioLogueado() -> Usuario? {
        guard let uid = UserDefaults.standard.string(forKey: "uidUsuario") else {
            return nil
        }

        let request: NSFetchRequest<Usuario> = Usuario.fetchRequest()
        request.predicate = NSPredicate(format: "uidFirebase == %@", uid)

        return try? conexionBD.fetch(request).first
    }
    
    static func obtenerTransacciones(usuario: Usuario) -> [Transaccion] {
        let request: NSFetchRequest<Transaccion> = Transaccion.fetchRequest()
        request.predicate = NSPredicate(format: "usuario == %@", usuario)
        request.sortDescriptors = [
            NSSortDescriptor(key: "fecha", ascending: false)
        ]
        return (try? conexionBD.fetch(request)) ?? []
    }

}
