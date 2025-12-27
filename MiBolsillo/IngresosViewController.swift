
import UIKit
import CoreData
import DGCharts

struct ResumenIngresoCategoria {
    let categoria: String
    let total: Double
}

class IngresosViewController: UIViewController {

    @IBOutlet weak var GraficoIngresos: PieChartView!
    @IBOutlet weak var TablaView: UITableView!
    @IBOutlet weak var filtrotiempo: UISegmentedControl!
    
    // MARK: - Datos
       var transacciones: [Transaccion] = []
       var transaccionesFiltradas: [Transaccion] = []
       var resumenes: [ResumenIngresoCategoria] = []

       // MARK: - Ciclo de vida
       override func viewDidLoad() {
           super.viewDidLoad()
           TablaView.delegate = self
           TablaView.dataSource = self

           configurarGrafico()
       }

       override func viewWillAppear(_ animated: Bool) {
           super.viewWillAppear(animated)
           cargarIngresosUsuarioActual()
           filtrarIngresos()
           navigationItem.hidesBackButton = true
           navigationItem.leftBarButtonItem = nil
       }

    // MARK: - Cargar ingresos
    func cargarIngresosUsuarioActual() {
        guard let usuario = ControladorPersistencia.usuarioLogueado() else {
            transacciones = []
            return
        }
        
        let contexto = ControladorPersistencia.conexionBD
        let request: NSFetchRequest<Transaccion> = Transaccion.fetchRequest()
        request.predicate = NSPredicate(
            format: "usuario == %@ AND categoria.esIngreso == YES",
            usuario
        )

        request.sortDescriptors = [
            NSSortDescriptor(key: "fecha", ascending: false)
        ]
        do {
            transacciones = try contexto.fetch(request)
        } catch {
            print("Error al cargar ingresos:", error)
            transacciones = []
        }
    }

       // MARK: - Filtro
       @IBAction func cambiarFiltro(_ sender: UISegmentedControl) {
           filtrarIngresos()
       }

       func filtrarIngresos() {
           let calendario = Calendar.current
           let hoy = Date()
           let filtradas = transacciones.filter { trans in
               guard let fecha = trans.fecha else { return false }
               switch filtrotiempo.selectedSegmentIndex {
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

           if filtrotiempo.selectedSegmentIndex == 0 {
               // SEMANA → detalle
               transaccionesFiltradas = filtradas
               resumenes = []
           } else {
               // MES / AÑO → total por categoría
               let agrupadas = Dictionary(grouping: filtradas) {
                   $0.categoria?.nombreCategoria ?? "Sin categoría"
               }
               resumenes = agrupadas.map { categoria, items in
                   ResumenIngresoCategoria(
                       categoria: categoria,
                       total: items.reduce(0) { $0 + $1.monto }
                   )
               }
               transaccionesFiltradas = []
           }
           cargarGrafico()
           TablaView.reloadData()
       }

       // MARK: - Gráfico
       func configurarGrafico() {
           GraficoIngresos.usePercentValuesEnabled = true
           GraficoIngresos.drawHoleEnabled = true
           GraficoIngresos.holeRadiusPercent = 0.55
           GraficoIngresos.transparentCircleRadiusPercent = 0.6
           GraficoIngresos.legend.enabled = true
           GraficoIngresos.legend.horizontalAlignment = .right
           GraficoIngresos.legend.verticalAlignment = .center
           GraficoIngresos.legend.orientation = .vertical
           GraficoIngresos.chartDescription.enabled = false
       }

       func cargarGrafico() {
           let fuenteDatos: [(String, Double)]
           if filtrotiempo.selectedSegmentIndex == 0 {
               let agrupadas = Dictionary(grouping: transaccionesFiltradas) {
                   $0.categoria?.nombreCategoria ?? "Sin categoría"
               }
               fuenteDatos = agrupadas.map { categoria, items in
                   (categoria, items.reduce(0) { $0 + $1.monto })
               }
           } else {
               fuenteDatos = resumenes.map { ($0.categoria, $0.total) }
           }
           let total = fuenteDatos.reduce(0) { $0 + $1.1 }
           guard total > 0 else {
               GraficoIngresos.data = nil
               return
           }
           let entries = fuenteDatos.map {
               PieChartDataEntry(value: ($0.1 / total) * 100, label: $0.0)
           }
           let dataSet = PieChartDataSet(entries: entries, label: "")
           dataSet.colors = ChartColorTemplates.material()
           dataSet.valueFormatter = DefaultValueFormatter(decimals: 1)
           GraficoIngresos.data = PieChartData(dataSet: dataSet)
           GraficoIngresos.notifyDataSetChanged()
       }
   }

   // MARK: - Tabla
   extension IngresosViewController: UITableViewDataSource, UITableViewDelegate {
       func tableView(_ tableView: UITableView,
                      numberOfRowsInSection section: Int) -> Int {
           return filtrotiempo.selectedSegmentIndex == 0
               ? transaccionesFiltradas.count
               : resumenes.count
       }

       func tableView(_ tableView: UITableView,
                      cellForRowAt indexPath: IndexPath) -> UITableViewCell {
           let cell = tableView.dequeueReusableCell(withIdentifier: "ingresoCell", for: indexPath)
           if filtrotiempo.selectedSegmentIndex == 0 {
               let t = transaccionesFiltradas[indexPath.row]
               let categoria = t.categoria?.nombreCategoria ?? "Sin categoría"
               let montoTexto = String(format: "S/ %.2f", t.monto)
               let fechaTexto = t.fecha.map {
                   DateFormatter.localizedString(from: $0, dateStyle: .short, timeStyle: .none)
               } ?? ""
               let nota = t.nota?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
               cell.textLabel?.text = "\(categoria) — \(montoTexto)"
               cell.detailTextLabel?.text = nota.isEmpty
                   ? fechaTexto
                   : "\(nota) • \(fechaTexto)"
           } else {
               let r = resumenes[indexPath.row]
               cell.textLabel?.text = r.categoria
               cell.detailTextLabel?.text =
                   "Total ingresado: S/ \(String(format: "%.2f", r.total))"
           }
           return cell
       }

   }

