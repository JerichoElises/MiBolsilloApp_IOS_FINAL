
import UIKit
import CoreData
import DGCharts

class InformeGastosViewController: UIViewController {
    
    @IBOutlet weak var periodoSegmented: UISegmentedControl!
    @IBOutlet weak var tipoGraficoSegmented: UISegmentedControl!
    @IBOutlet weak var pieChartView: PieChartView!
    @IBOutlet weak var barChartView: BarChartView!
    @IBOutlet weak var tableView: UITableView!
    
    struct GastoResumen {
        let categoria: String
        let monto: Double
    }

    enum Periodo {
        case hoy, semanal, mensual
    }

    private var resumenGastos: [GastoResumen] = []
    private var transacciones: [Transaccion] = []

    private lazy var monedaFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .currency // Formato de la moneda
        f.currencySymbol = "S/ "
        return f
    }()

    

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Informe de Gastos"
        tableView.delegate = self
        tableView.dataSource = self
        configurarCharts()
        cargarDatos(periodo: .mensual) // Por defecto carga mensual
        navigationItem.leftBarButtonItem = nil
        navigationItem.hidesBackButton = true
    }

    // MARK: - Interfaz
    @IBAction func cambiarPeriodo(_ sender: UISegmentedControl) {
        let periodo: Periodo = [.mensual, .semanal, .hoy][sender.selectedSegmentIndex]
        cargarDatos(periodo: periodo)
    }

    // MARK: - Data
    func cargarDatos(periodo: Periodo) {
        guard let usuario = ControladorPersistencia.usuarioLogueado() else { return }

        let (inicio, fin) = rangoFechas(periodo)

        let request: NSFetchRequest<Transaccion> = Transaccion.fetchRequest()
        request.predicate = NSPredicate(
            format: "usuario == %@ AND categoria.esIngreso == NO AND fecha >= %@ AND fecha < %@",
            usuario, inicio as NSDate, fin as NSDate
        )

        transacciones = (try? ControladorPersistencia.conexionBD.fetch(request)) ?? []
        procesarResumen(transacciones)
        actualizarUI()
    }

    func procesarResumen(_ transacciones: [Transaccion]) {
            // Agrupa las transacciones dependiendo de las categorías
            resumenGastos = Dictionary(grouping: transacciones) {
                $0.categoria?.nombreCategoria ?? "Sin categoría"
            }.map {
                GastoResumen(
                    categoria: $0.key,
                    monto: $0.value.reduce(0) { $0 + $1.monto }
                )
            }.sorted { $0.monto > $1.monto }
        }
    // MARK: - UI Update
    func actualizarUI() {
        actualizarPieChart()
        tableView.reloadData()
    }

    // MARK: - Charts
    func configurarCharts() {
        configurarPieChart()
    }

    func configurarPieChart() {
        pieChartView.usePercentValuesEnabled = true
        pieChartView.drawHoleEnabled = true
        pieChartView.drawEntryLabelsEnabled = false
        pieChartView.legend.verticalAlignment = .center
        pieChartView.legend.horizontalAlignment = .right
        pieChartView.legend.orientation = .vertical
    }

    func actualizarPieChart() {
           let entries = resumenGastos.map {
               PieChartDataEntry(value: $0.monto, label: $0.categoria)
           }
        
           let dataSet = PieChartDataSet(entries: entries)
           dataSet.colors = ChartColorTemplates.material()
           let data = PieChartData(dataSet: dataSet)
           pieChartView.data = data
           pieChartView.animate(xAxisDuration: 0.6)
       }

    // MARK: - Fechas
    func rangoFechas(_ periodo: Periodo) -> (Date, Date) {
        let cal = Calendar.current
        let hoy = Date()
        let fin = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: hoy))!
        switch periodo {
        case .hoy:
            return (cal.startOfDay(for: hoy), fin)
        case .semanal:
            return (cal.dateInterval(of: .weekOfYear, for: hoy)?.start ?? hoy, fin)
        case .mensual:
            let comp = cal.dateComponents([.year, .month], from: hoy)
            return (cal.date(from: comp) ?? hoy, fin)
        }
    }
}


//MARK: - Procolos TableView
extension InformeGastosViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        resumenGastos.count
    }
    func tableView(_ tableView: UITableView,
                   cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "gastoCell", for: indexPath)
        let item = resumenGastos[indexPath.row]
        cell.textLabel?.text = item.categoria
        cell.detailTextLabel?.text = monedaFormatter.string(
            from: NSNumber(value: item.monto)
        )
        return cell
    }
}
