
import UIKit
import CoreData

class InicioViewController: UIViewController {
    
    @IBOutlet weak var lblSaldoTotal: UILabel!
    @IBOutlet weak var tableView: UITableView!
    @IBOutlet weak var ImagendeUsuario: UIImageView!
    
    var usuarioActual: Usuario?
    var transaccionesPorDia: [(fecha: Date, items: [Transaccion])] = []
    
    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.delegate = self
        tableView.dataSource = self
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        cargarDatos()
    }
    
    func cargarDatos() {
        guard let usuario = ControladorPersistencia.usuarioLogueado() else {
            mostrarAlerta("Error", "No hay sesión activa")
            redirigirALogin()
            return
        }
        usuarioActual = usuario
        
        if let imagenData = usuario.fotoPerfil {
            ImagendeUsuario.image = UIImage(data: imagenData)
        } else {
            ImagendeUsuario.image = UIImage(named: "perfilDefault")
        }
        ImagendeUsuario.layer.cornerRadius = ImagendeUsuario.frame.size.width / 2
        ImagendeUsuario.layer.masksToBounds = true
        
        let transacciones = ControladorPersistencia.obtenerTransacciones(usuario: usuario)
        calcularSaldo(transacciones)
        agruparPorDia(transacciones)
    }
    
    func calcularSaldo(_ transacciones: [Transaccion]) {
        let saldo = transacciones.reduce(0) {
            $0 + (($1.categoria?.esIngreso ?? false) ? $1.monto : -$1.monto)
        }
        lblSaldoTotal.text = formatoMoneda(saldo)
        lblSaldoTotal.textColor = saldo >= 0 ? .systemGreen : .systemRed
    }
    
    func agruparPorDia(_ transacciones: [Transaccion]) {
        let calendario = Calendar.current
        let agrupadas = Dictionary(grouping: transacciones) {
            calendario.startOfDay(for: $0.fecha ?? Date())
        }
        transaccionesPorDia = agrupadas.map { ($0.key, $0.value) }.sorted { $0.0 > $1.0 }
        tableView.reloadData()
    }
    
    func formatoMoneda(_ monto: Double) -> String {
        let fMoneda = NumberFormatter()
        fMoneda.numberStyle = .currency
        fMoneda.currencySymbol = "S/ "
        return fMoneda.string(from: NSNumber(value: monto)) ?? "S/ 0.00"
    }
    
    func mostrarAlerta(_ titulo: String, _ mensaje: String) {
        let alerta = UIAlertController(title: titulo, message: mensaje, preferredStyle: .alert)
        alerta.addAction(UIAlertAction(title: "OK", style: .default))
        present(alerta, animated: true)
    }
    
    func redirigirALogin() {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        guard let loginVC = storyboard.instantiateViewController(withIdentifier: "LoginViewController") as? LoginViewController else { return }
        loginVC.modalPresentationStyle = .fullScreen
        present(loginVC, animated: true)
    }
}

// MARK: - Protocolos de TableView
extension InicioViewController: UITableViewDataSource, UITableViewDelegate {
    
    func numberOfSections(in tableView: UITableView) -> Int {
        transaccionesPorDia.count
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        transaccionesPorDia[section].items.count
    }
    
    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: transaccionesPorDia[section].fecha)
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "transaccionCell", for: indexPath)
        let transaccion = transaccionesPorDia[indexPath.section].items[indexPath.row]
        let esIngreso = transaccion.categoria?.esIngreso ?? false
        cell.textLabel?.text = transaccion.categoria?.nombreCategoria ?? "Sin categoría"
        cell.detailTextLabel?.text = formatoMoneda(transaccion.monto)
        cell.detailTextLabel?.textColor = esIngreso ? .systemGreen : .systemRed
        return cell
    }
}
