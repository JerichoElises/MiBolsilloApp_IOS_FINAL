
import UIKit
import CoreData

class CategoriaViewController: UIViewController{
    
    @IBOutlet weak var lblNuevaCategoria: UILabel!
    @IBOutlet weak var lblCategorias: UILabel!
    @IBOutlet weak var txtCategoria: UITextField!
    @IBOutlet weak var ingresoEgreso: UISegmentedControl!
    @IBOutlet weak var tableView: UITableView!
    
    var categorias: [Categoria] = []
    var usuarioActual: Usuario?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.dataSource = self
        tableView.delegate = self
        usuarioActual = ControladorPersistencia.usuarioLogueado()
        cargarCategorias()
    }
    
    // MARK: - Boton añadir
    @IBAction func btnAnadir(_ sender: Any) {
        //Validacion de campos
        guard let nombre = txtCategoria.text, !nombre.trimmingCharacters(in: .whitespaces).isEmpty else {
                mostrarAlerta("Error", "Ingresa un nombre de categoría")
                return
            }
            guard let usuario = usuarioActual else {
                mostrarAlerta("Error", "Usuario no encontrado")
                return
            }
        //Creacion de categoria
            let bd = ControladorPersistencia.conexionBD
            let nuevaCategoria = Categoria(context: bd)
                nuevaCategoria.nombreCategoria = nombre
                nuevaCategoria.usuario = usuario
                nuevaCategoria.esIngreso = ingresoEgreso.selectedSegmentIndex == 0
            do {
                try bd.save()
                txtCategoria.text = ""
                ingresoEgreso.selectedSegmentIndex = 0
                cargarCategorias()
            } catch {
                mostrarAlerta("Error", "No se guardo la categoría")
            }
        }
    
    //Cargar Categorias CoreData
   func cargarCategorias() {
       guard let usuario = usuarioActual else { return }
        let contexto = ControladorPersistencia.conexionBD
        let request: NSFetchRequest<Categoria> = Categoria.fetchRequest()
        request.predicate = NSPredicate(format: "usuario == %@", usuario)
        do {
            categorias = try contexto.fetch(request)
            tableView.reloadData()
        } catch {
            print("Error al cargar categorías:", error)
        }
    }

    func mostrarAlerta(_ titulo: String, _ mensaje: String) {
            let alert = UIAlertController(title: titulo,
                                          message: mensaje,
                                          preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
        }
}
 
//MARK: - Protocolos TableView

extension CategoriaViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return categorias.count
    }
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "categoriaCell", for: indexPath)
           let categoria = categorias[indexPath.row]
           cell.textLabel?.text = categoria.nombreCategoria
           cell.detailTextLabel?.text = categoria.esIngreso ? "Ingreso (+)" : "Egreso (-)"
           return cell
       }

    func tableView(_ tableView: UITableView,
                   commit editingStyle: UITableViewCell.EditingStyle,
                   forRowAt indexPath: IndexPath) {
        if editingStyle == .delete {
            let categoriaAEliminar = categorias[indexPath.row]
            let contexto = ControladorPersistencia.conexionBD
            contexto.delete(categoriaAEliminar)
            do {
                try contexto.save()
                categorias.remove(at: indexPath.row)
                tableView.deleteRows(at: [indexPath], with: .automatic)
            } catch {
                mostrarAlerta("Error", "No se pudo eliminar la categoría")
            }
        }
    }
    
    func tableView(_ tableView: UITableView,
                   titleForDeleteConfirmationButtonForRowAt indexPath: IndexPath) -> String? {
        return "Eliminar"
    }

}
   



    
  


