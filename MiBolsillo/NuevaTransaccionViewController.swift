
import UIKit
import CoreData

class NuevaTransaccionViewController: UIViewController {

    @IBOutlet weak var notaTextView: UITextView!
    @IBOutlet weak var categoriaPickerView: UIPickerView!
    @IBOutlet weak var montoTextField: UITextField!
    @IBOutlet weak var fechaDatePicker: UIDatePicker!
    
        var categorias: [Categoria] = []
        var categoriaSeleccionada: Categoria?
        var usuarioActual: Usuario?
    
        override func viewDidLoad() {
            super.viewDidLoad()

            categoriaPickerView.dataSource = self
            categoriaPickerView.delegate = self
            
            montoTextField.keyboardType = .decimalPad
            agregarToolbarDecimalPad()
            
            fechaDatePicker.maximumDate = Date()

            notaTextView.delegate = self
            notaTextView.text = "Descripción (opcional)"
            notaTextView.textColor = .darkGray

            let tap = UITapGestureRecognizer(target: self, action: #selector(cerrarTeclado))
            tap.cancelsTouchesInView = false
            view.addGestureRecognizer(tap)
        }

        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            obtenerUsuarioActual()
            cargarCategorias()
        }

        func obtenerUsuarioActual() {
            guard let usuario = ControladorPersistencia.usuarioLogueado() else {
                usuarioActual = nil
                print("No hay usuario logueado")
                return
            }
            usuarioActual = usuario
        }

        func cargarCategorias() {
            guard let usuario = usuarioActual else { return }

            let request: NSFetchRequest<Categoria> = Categoria.fetchRequest()
            request.predicate = NSPredicate(format: "usuario == %@", usuario)

            do {
                categorias = try ControladorPersistencia.conexionBD.fetch(request)
                categoriaPickerView.reloadAllComponents()

                // Seleccionar la primera categoría por defecto
                if categoriaSeleccionada == nil, categorias.count > 0 {
                    categoriaSeleccionada = categorias[0]
                    categoriaPickerView.selectRow(0, inComponent: 0, animated: false)
                }
            } catch {
                categorias = []
                print("Error al cargar categorías:", error)
            }
        }

        // MARK: - Boton guardar
        @IBAction func btnAgregar(_ sender: UIButton) {
            guard let usuario = usuarioActual else {
                mostrarAlerta("Error", "Usuario no encontrado")
                return
            }

            if categoriaSeleccionada == nil, categorias.count > 0 {
                categoriaSeleccionada = categorias[0]
            }

            guard let categoria = categoriaSeleccionada else {
                mostrarAlerta("Error", "Selecciona una categoría")
                return
            }

            guard let textoMonto = montoTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
                  let monto = Double(textoMonto.replacingOccurrences(of: ",", with: ".")),
                  monto > 0 else {
                mostrarAlerta("Error", "Monto inválido")
                return
            }

            // Crear transaccion en Core Data
            let nueva = Transaccion(context: ControladorPersistencia.conexionBD)
            nueva.monto = monto
            nueva.fecha = fechaDatePicker.date
            nueva.usuario = usuario
            nueva.categoria = categoria

            nueva.nota = (notaTextView.textColor == .darkGray) ? "" : notaTextView.text

            do {
                try ControladorPersistencia.conexionBD.save()
                let tipo = categoria.esIngreso ? "Ingreso" : "Gasto"
                mostrarAlerta("Éxito", "\(tipo) guardado correctamente")
                limpiarFormulario()
            } catch {
                mostrarAlerta("Error", "No se pudo guardar la transacción")
                print(error)
            }
        }

        func limpiarFormulario() {
            montoTextField.text = ""
            fechaDatePicker.date = Date()
            notaTextView.text = "Descripción (opcional)"
            notaTextView.textColor = .darkGray
            if categorias.count > 0 {
                categoriaSeleccionada = categorias[0]
                categoriaPickerView.selectRow(0, inComponent: 0, animated: false)
            }
        }

        func mostrarAlerta(_ titulo: String, _ mensaje: String) {
            let alert = UIAlertController(title: titulo, message: mensaje, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
        }

        @objc func cerrarTeclado() {
            view.endEditing(true)
        }

        private func agregarToolbarDecimalPad() {
            let toolbar = UIToolbar()
            toolbar.sizeToFit()
            montoTextField.inputAccessoryView = toolbar
        }

        @objc private func doneDecimalPad() {
            montoTextField.resignFirstResponder()
        }
    }

    // MARK: - PickerView
    extension NuevaTransaccionViewController: UIPickerViewDataSource, UIPickerViewDelegate {
        func numberOfComponents(in pickerView: UIPickerView) -> Int { 1 }
        
        func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int {
            categorias.count
        }

        func pickerView(_ pickerView: UIPickerView, titleForRow row: Int, forComponent component: Int) -> String? {
            let cat = categorias[row]
            let signo = cat.esIngreso ? "+" : "-"
            return "\(cat.nombreCategoria ?? "") (\(signo))"
        }

        func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
            categoriaSeleccionada = categorias[row]
        }
    }

    extension NuevaTransaccionViewController: UITextViewDelegate {
        func textViewDidBeginEditing(_ textView: UITextView) {
            if textView.textColor == .darkGray {
                textView.text = ""
                textView.textColor = .label
            }
        }
        
        func textViewDidEndEditing(_ textView: UITextView) {
            if textView.text.isEmpty {
                textView.text = "Descripción (opcional)"
                textView.textColor = .darkGray
            }
        }
    }
