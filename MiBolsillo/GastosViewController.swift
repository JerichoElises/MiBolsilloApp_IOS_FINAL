
import UIKit
import CoreData
import DGCharts

struct ResumenCategoria {
    let categoria: String
    let total: Double
}
class GastosViewController: UIViewController {
    
    @IBOutlet weak var filtrosSegmented: UISegmentedControl!
    @IBOutlet weak var graficoChartView: PieChartView!
    @IBOutlet weak var tableView: UITableView!
    
       var transacciones: [Transaccion] = []
       var transaccionesFiltradas: [Transaccion] = []
       var resumenes: [ResumenCategoria] = []

       override func viewDidLoad() {
           super.viewDidLoad()
           title = "Gastos"
           tableView.delegate = self
           tableView.dataSource = self
           configurarGrafico()
       }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        cargarTransaccionesParaUsuarioActual()
        filtrarTransacciones()
    }
    // MARK: - Transacciones desde Core Data
    func cargarTransaccionesParaUsuarioActual() {
        guard let usuario = ControladorPersistencia.usuarioLogueado() else {
            transacciones = []
            return
        }
        let contexto = ControladorPersistencia.conexionBD
        let request: NSFetchRequest<Transaccion> = Transaccion.fetchRequest()
        request.predicate = NSPredicate(
            format: "usuario == %@ AND categoria.esIngreso == NO",
            usuario
        )
        request.sortDescriptors = [
            NSSortDescriptor(key: "fecha", ascending: false)
        ]
        do {
            transacciones = try contexto.fetch(request)
        } catch {
            print("Error al cargar gastos:", error)
            transacciones = []
        }
    }

       // MARK: - Filtros
       @IBAction func cambiarFiltro(_ sender: UISegmentedControl) {
           filtrarTransacciones()
       }

       func filtrarTransacciones() {
           let calendario = Calendar.current
           let hoy = Date()
           let filtradas = transacciones.filter { trans in
               guard let fecha = trans.fecha else { return false }
               switch filtrosSegmented.selectedSegmentIndex {
               case 0: // Semana
                   return calendario.isDate(fecha, equalTo: hoy, toGranularity: .weekOfYear)
               case 1: // Mes
                   return calendario.isDate(fecha, equalTo: hoy, toGranularity: .month)
               case 2: // Año
                   return calendario.isDate(fecha, equalTo: hoy, toGranularity: .year)
               default:
                   return false
               }
           }
           if filtrosSegmented.selectedSegmentIndex == 0 {
               // SEMANA → detalle
               transaccionesFiltradas = filtradas
               resumenes = []
           } else {
               let agrupadas = Dictionary(grouping: filtradas) {
                   $0.categoria?.nombreCategoria ?? "Sin categoría"
               }
               resumenes = agrupadas.map { categoria, items in
                   ResumenCategoria(
                       categoria: categoria,
                       total: items.reduce(0) { $0 + $1.monto }
                   )
               }
               transaccionesFiltradas = []
           }
           cargarGrafico()
           tableView.reloadData()
       }
       // MARK: - Gráfico circular
       func configurarGrafico() {
           graficoChartView.usePercentValuesEnabled = true
           graficoChartView.drawHoleEnabled = true
           graficoChartView.holeRadiusPercent = 0.55
           graficoChartView.transparentCircleRadiusPercent = 0.6
           graficoChartView.legend.enabled = true
           graficoChartView.legend.horizontalAlignment = .right
           graficoChartView.legend.verticalAlignment = .center
           graficoChartView.legend.orientation = .vertical
           graficoChartView.chartDescription.enabled = false
       }

       func cargarGrafico() {
           let fuenteDatos: [(String, Double)]
           if filtrosSegmented.selectedSegmentIndex == 0 {
               // Semana => sumar por categoría
               let agrupadas = Dictionary(grouping: transaccionesFiltradas) {
                   $0.categoria?.nombreCategoria ?? "Sin categoría"
               }
               fuenteDatos = agrupadas.map { categoria, items in
                   (categoria, items.reduce(0) { $0 + $1.monto })
               }
           } else {
               // Mes / Año en resumen
               fuenteDatos = resumenes.map { ($0.categoria, $0.total) }
           }
           let total = fuenteDatos.reduce(0) { $0 + $1.1 }
           guard total > 0 else {
               graficoChartView.data = nil
               return
           }
           let entries = fuenteDatos.map {
               PieChartDataEntry(value: ($0.1 / total) * 100, label: $0.0)
           }
           let dataSet = PieChartDataSet(entries: entries, label: "")
           dataSet.colors = ChartColorTemplates.material()
           dataSet.valueFormatter = DefaultValueFormatter(decimals: 1)
           graficoChartView.data = PieChartData(dataSet: dataSet)
           graficoChartView.notifyDataSetChanged()
       }
   }

   // MARK: - Tabla de transaccion
   extension GastosViewController: UITableViewDataSource, UITableViewDelegate {
       
       func tableView(_ tableView: UITableView,
                      numberOfRowsInSection section: Int) -> Int {
           return filtrosSegmented.selectedSegmentIndex == 0
               ? transaccionesFiltradas.count
               : resumenes.count
       }
       
       //MARK: - configuracion de cada celda
       func tableView(_ tableView: UITableView,
                      cellForRowAt indexPath: IndexPath) -> UITableViewCell {
           let cell = tableView.dequeueReusableCell(withIdentifier: "gastoCell", for: indexPath)
           if filtrosSegmented.selectedSegmentIndex == 0 {
               //  SEMANA → detalle
               let t = transaccionesFiltradas[indexPath.row]
               let categoria = t.categoria?.nombreCategoria ?? "Sin categoría"
               let montoTexto = String(format: "S/ %.2f", t.monto)
               let fechaTexto = t.fecha.map {
                   DateFormatter.localizedString(from: $0, dateStyle: .short, timeStyle: .none)
               } ?? ""
               cell.textLabel?.text = "\(categoria) — \(montoTexto)"
               if let nota = t.nota, !nota.isEmpty {
                   cell.detailTextLabel?.text = "\(nota) • \(fechaTexto)"
               } else {
                   cell.detailTextLabel?.text = fechaTexto
               }
               
           } else {
               // MES / AÑO → resumen por categoría
               let r = resumenes[indexPath.row]
               cell.textLabel?.text = r.categoria
               cell.detailTextLabel?.text = "Total gastado: S/ \(String(format: "%.2f", r.total))"
           }
           return cell
       }
   }
