package com.vetcare.controller;

import com.vetcare.config.AccessControl;
import com.vetcare.config.SessionManager;
import com.vetcare.dao.CatalogoDAO;
import com.vetcare.dao.CatalogoTipo;
import com.vetcare.dao.CierreCajaDAO;
import com.vetcare.dao.ClienteDAO;
import com.vetcare.dao.ConsultaDAO;
import com.vetcare.dao.FacturaDAO;
import com.vetcare.dao.PacienteDAO;
import com.vetcare.dao.ProductoDAO;
import com.vetcare.dao.ServicioDAO;
import com.vetcare.model.CatalogoItem;
import com.vetcare.model.CierreCaja;
import com.vetcare.model.Cliente;
import com.vetcare.model.Consulta;
import com.vetcare.model.DetalleFactura;
import com.vetcare.model.Factura;
import com.vetcare.model.Paciente;
import com.vetcare.model.Producto;
import com.vetcare.model.Servicio;
import com.vetcare.util.AlertUtil;
import com.vetcare.util.AppIconUtil;
import com.vetcare.util.IconFactory;
import com.vetcare.view.FacturaImpresionDialog;
import com.vetcare.view.FacturaView;
import com.vetcare.view.UiComponents;
import javafx.beans.property.SimpleStringProperty;
import javafx.collections.FXCollections;
import javafx.collections.ObservableList;
import javafx.collections.transformation.FilteredList;
import javafx.event.ActionEvent;
import javafx.geometry.Insets;
import javafx.scene.Node;
import javafx.scene.control.Button;
import javafx.scene.control.ButtonBar;
import javafx.scene.control.ButtonType;
import javafx.scene.control.ComboBox;
import javafx.scene.control.Dialog;
import javafx.scene.control.Label;
import javafx.scene.control.ListCell;
import javafx.scene.control.RadioButton;
import javafx.scene.control.TableColumn;
import javafx.scene.control.TableView;
import javafx.scene.control.TextField;
import javafx.scene.control.ToggleGroup;
import javafx.scene.control.Tooltip;
import javafx.scene.layout.HBox;
import javafx.scene.layout.VBox;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

public class FacturaController {

    private static final String MSG_CAJA_REQUERIDA
            = "No puedes realizar operaciones de facturación sin haber realizado la apertura de caja";

    private final FacturaView view;
    private final FacturaDAO dao = new FacturaDAO();
    private final CierreCajaDAO cierreCajaDAO = new CierreCajaDAO();
    private final ClienteDAO clienteDAO = new ClienteDAO();
    private final ConsultaDAO consultaDAO = new ConsultaDAO();
    private final PacienteDAO pacienteDAO = new PacienteDAO();
    private final CatalogoDAO catalogoDAO = new CatalogoDAO();
    private final ServicioDAO servicioDAO = new ServicioDAO();
    private final ProductoDAO productoDAO = new ProductoDAO();
    private final ObservableList<Factura> master = FXCollections.observableArrayList();
    private final FilteredList<Factura> filtered;
    private CierreCaja cajaAbiertaActual;

    public FacturaController(FacturaView view) {
        this(view, null);
    }

    public FacturaController(FacturaView view, Runnable onAbrirCierreCaja) {
        this.view = view;
        this.filtered = new FilteredList<>(master, f -> true);
        view.getTabla().setItems(filtered);

        if (onAbrirCierreCaja != null) {
            view.getBtnCierreCaja().setOnAction(e -> onAbrirCierreCaja.run());
        } else {
            view.getBtnCierreCaja().setVisible(false);
            view.getBtnCierreCaja().setManaged(false);
        }

        view.getBtnAbrirCajaDirecto().setOnAction(e
                -> CierreCajaController.mostrarDialogoApertura(view.getScene(), cierreCajaDAO)
                        .ifPresent(idCierre -> {
                            actualizarEstadoCaja();
                            cargar();
                        })
        );

        view.getBtnRefrescar().setOnAction(e -> {
            actualizarEstadoCaja();
            cargar();
        });
        view.getChkInactivos().setOnAction(e -> cargar());
        view.getTxtBuscar().textProperty().addListener((o, ov, nv) -> {
            String t = nv == null ? "" : nv.trim().toLowerCase();
            filtered.setPredicate(f -> t.isEmpty()
                    || String.valueOf(f.getIdFactura()).contains(t)
                    || (f.getTipoServicio() != null && f.getTipoServicio().toLowerCase().contains(t))
                    || f.getNombreCliente().toLowerCase().contains(t)
                    || f.getMetodoPago().toLowerCase().contains(t)
                    || f.getEstadoFactura().toLowerCase().contains(t));
        });

        view.getBtnNuevo().setOnAction(e -> {
            if (!validarCajaAbiertaConAlerta()) {
                return;
            }
            abrirFormulario(null);
        });
        view.getBtnEditar().setOnAction(e -> {
            if (!validarCajaAbiertaConAlerta()) {
                return;
            }
            Factura sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección", "Selecciona una factura.");
                return;
            }
            if (sel.perteneceACajaCerrada()) {
                AlertUtil.warning("Caja cerrada",
                        "No se pueden registrar nuevos pagos ni modificar la factura #" + sel.getIdFactura()
                        + " porque pertenece a una caja cerrada (#" + sel.getIdCierre() + ").");
                return;
            }
            abrirFormulario(sel);
        });
        view.getBtnDetalles().setOnAction(e -> {
            Factura sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección", "Selecciona una factura para gestionar sus ítems.");
                return;
            }
            abrirDetalles(sel);
        });
        view.getBtnImprimir().setOnAction(e -> {
            Factura sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección", "Selecciona una factura para imprimir.");
                return;
            }
            FacturaImpresionDialog.mostrar(sel, view.getScene() != null ? view.getScene().getWindow() : null);
        });
        if (!AccessControl.puedeDesactivarRegistrosGenerales()) {
            view.getBtnEliminar().setVisible(false);
            view.getBtnEliminar().setManaged(false);
            view.getBtnRestaurar().setVisible(false);
            view.getBtnRestaurar().setManaged(false);
            view.getChkInactivos().setVisible(false);
            view.getChkInactivos().setManaged(false);
        }

        view.getBtnEliminar().setOnAction(e -> {
            if (!AccessControl.verificarPermisoConAlerta(AccessControl.puedeDesactivarRegistrosGenerales(), "desactivar facturas")) {
                return;
            }
            Factura sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                return;
            }
            if (AlertUtil.confirm("Eliminado Lógico", "¿Desactivar la factura #" + sel.getIdFactura() + "?")) {
                try {
                    dao.eliminar(sel.getIdFactura());
                    cargar();
                } catch (Exception ex) {
                    AlertUtil.sqlError("desactivar factura", ex);
                }
            }
        });
        view.getBtnRestaurar().setOnAction(e -> {
            if (!AccessControl.verificarPermisoConAlerta(AccessControl.puedeDesactivarRegistrosGenerales(), "restaurar facturas")) {
                return;
            }
            Factura sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                return;
            }
            try {
                dao.restaurar(sel.getIdFactura());
                cargar();
            } catch (Exception ex) {
                AlertUtil.sqlError("restaurar factura", ex);
            }
        });

        actualizarEstadoCaja();
        cargar();
    }

    public void actualizarEstadoCaja() {
        try {
            cajaAbiertaActual = cierreCajaDAO.obtenerAbierto().orElse(null);
            boolean abierta = (cajaAbiertaActual != null && cajaAbiertaActual.estaAbierta());
            view.getBtnNuevo().setDisable(!abierta);
            view.getBtnEditar().setDisable(!abierta);

            if (abierta) {
                String resumen = "Saldo inicial: L. " + cajaAbiertaActual.getSaldoInicial()
                        + " · Ingresos pagados: L. " + cajaAbiertaActual.getTotalIngresos()
                        + " · Efectivo esperado: L. " + cajaAbiertaActual.getEfectivoEsperado();
                view.actualizarBannerCajaAbierta(
                        cajaAbiertaActual.getIdCierre(),
                        cajaAbiertaActual.getNombreResponsable(),
                        resumen
                );
            } else {
                view.actualizarBannerCajaCerrada();
            }
        } catch (Exception ex) {
            cajaAbiertaActual = null;
            view.getBtnNuevo().setDisable(true);
            view.getBtnEditar().setDisable(true);
            view.actualizarBannerCajaCerrada();
            AlertUtil.sqlError("verificar el estado de caja", ex);
        }
    }

    private boolean validarCajaAbiertaConAlerta() {
        actualizarEstadoCaja();
        if (cajaAbiertaActual == null || !cajaAbiertaActual.estaAbierta()) {
            AlertUtil.warning("Apertura de caja requerida", MSG_CAJA_REQUERIDA);
            return false;
        }
        return true;
    }

    public void cargar() {
        try {
            boolean incluirInactivos = AccessControl.puedeDesactivarRegistrosGenerales() && view.getChkInactivos().isSelected();
            List<Factura> lista = dao.listar(incluirInactivos);
            lista.sort(Comparator.comparingInt(Factura::getIdFactura));
            master.setAll(lista);
            actualizarEstadoCaja();
        } catch (Exception ex) {
            AlertUtil.sqlError("cargar facturas", ex);
        }
    }

    private void abrirFormulario(Factura existente) {
        if (!validarCajaAbiertaConAlerta()) {
            return;
        }
        boolean esNuevo = (existente == null);
        if (!esNuevo && existente.perteneceACajaCerrada()) {
            AlertUtil.warning("Caja cerrada",
                    "No se pueden registrar nuevos pagos ni modificar facturas de una caja cerrada.");
            return;
        }
        try {
            List<Cliente> clientes = clienteDAO.listar(false);
            List<CatalogoItem> estados = catalogoDAO.listar(CatalogoTipo.ESTADO_FACTURA, false);
            List<CatalogoItem> metodos = catalogoDAO.listar(CatalogoTipo.METODO_PAGO, false);
            List<Consulta> consultas = consultaDAO.listar(false);
            List<Servicio> servicios = esNuevo ? servicioDAO.listar(false) : List.of();
            List<CatalogoItem> tiposItem = esNuevo ? catalogoDAO.listar(CatalogoTipo.TIPO_ITEM, false) : List.of();
            Map<String, String> clientePorPaciente = pacienteDAO.listar(true).stream()
                    .collect(Collectors.toMap(Paciente::getCodigoPaciente, Paciente::getIdCliente, (a, b) -> a));

            if (clientes.isEmpty() || estados.isEmpty() || metodos.isEmpty()) {
                AlertUtil.warning("Catálogos requeridos", "Asegúrate de tener clientes, estados de factura y métodos de pago activos.");
                return;
            }

            Dialog<Factura> dialog = new Dialog<>();
            AppIconUtil.configurarDialogo(dialog, view.getScene() != null ? view.getScene().getWindow() : null);
            dialog.setTitle(esNuevo ? "Nueva Factura" : "Editar Factura #" + existente.getIdFactura());
            dialog.getDialogPane().setStyle("-fx-background-color: #FFFFFF;");

            ButtonType btnGuardar = new ButtonType("Guardar", ButtonBar.ButtonData.OK_DONE);
            ButtonType btnCancelar = new ButtonType("Cancelar", ButtonBar.ButtonData.CANCEL_CLOSE);
            dialog.getDialogPane().getButtonTypes().addAll(btnGuardar, btnCancelar);

            // 1. Primer campo: ID de la factura (solo lectura, conserva generación automática)
            int idMostrar = esNuevo ? dao.obtenerProximoId() : existente.getIdFactura();
            TextField txtIdFactura = new TextField(esNuevo ? ("#" + idMostrar + " (Automático)") : ("#" + idMostrar));
            txtIdFactura.setEditable(false);
            txtIdFactura.setFocusTraversable(false);
            txtIdFactura.setStyle("-fx-background-color: #F0FDFA; -fx-border-color: #99F6E4; "
                    + "-fx-border-radius: 8; -fx-background-radius: 8; "
                    + "-fx-text-fill: #0D3538; -fx-font-weight: bold;");
            txtIdFactura.setTooltip(new Tooltip("Identificador generado automáticamente por el sistema"));

            // 2. Segundo campo: Tipo de servicio (inmediatamente después del ID)
            final ComboBox<Servicio> cmbTipoServicio;
            final Node controlTipoServicio;
            if (esNuevo) {
                cmbTipoServicio = new ComboBox<>();
                cmbTipoServicio.setMaxWidth(Double.MAX_VALUE);
                cmbTipoServicio.getItems().add(null);
                cmbTipoServicio.getItems().addAll(servicios);
                cmbTipoServicio.setCellFactory(lv -> new ListCell<>() {
                    @Override
                    protected void updateItem(Servicio item, boolean empty) {
                        super.updateItem(item, empty);
                        if (empty) {
                            setText(null);
                        } else if (item == null) {
                            setText("Sin servicio inicial (agregar ítems después)");
                        } else {
                            setText(item.toString());
                        }
                    }
                });
                cmbTipoServicio.setButtonCell(new ListCell<>() {
                    @Override
                    protected void updateItem(Servicio item, boolean empty) {
                        super.updateItem(item, empty);
                        if (empty || item == null) {
                            setText("Sin servicio inicial (agregar ítems después)");
                        } else {
                            setText(item.toString());
                        }
                    }
                });
                cmbTipoServicio.getSelectionModel().selectFirst();
                controlTipoServicio = cmbTipoServicio;
            } else {
                cmbTipoServicio = null;
                String resumenServicio = existente.getTipoServicio() != null && !existente.getTipoServicio().isBlank()
                        ? existente.getTipoServicio()
                        : "Sin ítems";
                TextField txtTipoServicio = new TextField(resumenServicio);
                txtTipoServicio.setEditable(false);
                txtTipoServicio.setFocusTraversable(false);
                txtTipoServicio.setStyle("-fx-background-color: #F8FAFC; -fx-border-color: #CBD5E1; "
                        + "-fx-border-radius: 8; -fx-background-radius: 8; -fx-text-fill: #334155;");
                txtTipoServicio.setTooltip(new Tooltip("Los servicios y productos se gestionan desde Detalles / Ítems"));
                controlTipoServicio = txtTipoServicio;
            }

            // 3. Demás campos en distribución lógica
            ComboBox<Cliente> cmbCli = new ComboBox<>(FXCollections.observableArrayList(clientes));
            cmbCli.setMaxWidth(Double.MAX_VALUE);
            cmbCli.setDisable(!esNuevo);

            ComboBox<CatalogoItem> cmbMet = new ComboBox<>(FXCollections.observableArrayList(metodos));
            cmbMet.setMaxWidth(Double.MAX_VALUE);

            ComboBox<Consulta> cmbCons = new ComboBox<>();
            cmbCons.setMaxWidth(Double.MAX_VALUE);
            cmbCons.setPromptText("Opcional: asociar consulta");

            // Último campo antes de los botones: Estado
            ComboBox<CatalogoItem> cmbEst = new ComboBox<>(FXCollections.observableArrayList(estados));
            cmbEst.setMaxWidth(Double.MAX_VALUE);

            Runnable actualizarConsultasCliente = () -> {
                Cliente cli = cmbCli.getValue();
                cmbCons.getItems().clear();
                cmbCons.getItems().add(null);
                if (cli != null) {
                    for (Consulta co : consultas) {
                        if (cli.getNumIdentidad().equals(clientePorPaciente.get(co.getIdPaciente()))) {
                            cmbCons.getItems().add(co);
                        }
                    }
                }
                cmbCons.getSelectionModel().selectFirst();
            };
            cmbCli.valueProperty().addListener((o, ov, nv) -> actualizarConsultasCliente.run());

            if (esNuevo) {
                cmbCli.getSelectionModel().selectFirst();
                cmbMet.getSelectionModel().selectFirst();
                cmbEst.getSelectionModel().selectFirst();
                actualizarConsultasCliente.run();
            } else {
                clientes.stream().filter(c -> c.getNumIdentidad().equals(existente.getIdCliente())).findFirst().ifPresent(cmbCli::setValue);
                if (cmbCli.getValue() == null) {
                    Cliente cliFallback = new Cliente();
                    cliFallback.setNumIdentidad(existente.getIdCliente());
                    cliFallback.setNombre(existente.getNombreCliente());
                    cliFallback.setApellidos("");
                    cmbCli.getItems().add(cliFallback);
                    cmbCli.setValue(cliFallback);
                }
                actualizarConsultasCliente.run();
                metodos.stream().filter(m -> m.getId() == existente.getIdMetodoPago()).findFirst().ifPresent(cmbMet::setValue);
                estados.stream().filter(es -> es.getId() == existente.getIdEstadoFactura()).findFirst().ifPresent(cmbEst::setValue);
                if (existente.getIdConsulta() != null) {
                    consultas.stream().filter(c -> c.getIdConsulta() == existente.getIdConsulta()).findFirst().ifPresent(cmbCons::setValue);
                }
            }

            VBox content = new VBox(12,
                    UiComponents.labeledField("ID de Factura", txtIdFactura),
                    UiComponents.labeledField("Tipo de servicio", controlTipoServicio),
                    UiComponents.labeledField("Cliente *", cmbCli),
                    UiComponents.labeledField("Método de Pago *", cmbMet),
                    UiComponents.labeledField("Consulta asociada (opcional)", cmbCons),
                    UiComponents.labeledField("Estado *", cmbEst)
            );
            content.setPadding(new Insets(16, 18, 12, 18));
            content.setPrefWidth(440);
            content.setStyle("-fx-background-color: #FFFFFF;");
            dialog.getDialogPane().setContent(content);

            Node guardarNode = dialog.getDialogPane().lookupButton(btnGuardar);
            if (guardarNode instanceof Button btnG) {
                btnG.getStyleClass().add("btn-primary");
                btnG.addEventFilter(ActionEvent.ACTION, ev -> {
                    if (cmbCli.getValue() == null || cmbEst.getValue() == null || cmbMet.getValue() == null) {
                        AlertUtil.warning("Campos requeridos", "Selecciona cliente, método de pago y estado de factura.");
                        ev.consume();
                        return;
                    }
                    if (esNuevo && cmbTipoServicio != null && cmbTipoServicio.getValue() != null) {
                        String estLower = cmbEst.getValue().getNombre() != null
                                ? cmbEst.getValue().getNombre().toLowerCase() : "";
                        if (estLower.contains("anulad") || estLower.contains("cancel")) {
                            AlertUtil.warning("Estado incompatible",
                                    "No se puede agregar un servicio inicial a una factura con estado Anulada. Selecciona otro estado o deja Tipo de servicio sin asignar.");
                            ev.consume();
                        }
                    }
                });
            }
            Node cancelarNode = dialog.getDialogPane().lookupButton(btnCancelar);
            if (cancelarNode instanceof Button btnC) {
                btnC.getStyleClass().add("btn-secondary");
            }

            dialog.setResultConverter(btn -> {
                if (btn == btnGuardar) {
                    Factura f = new Factura();
                    if (!esNuevo) {
                        f.setIdFactura(existente.getIdFactura());
                    }
                    f.setIdCliente(cmbCli.getValue().getNumIdentidad());
                    f.setIdEstadoFactura(cmbEst.getValue().getId());
                    f.setEstadoFactura(cmbEst.getValue().getNombre());
                    f.setIdMetodoPago(cmbMet.getValue().getId());
                    f.setIdConsulta(cmbCons.getValue() != null ? cmbCons.getValue().getIdConsulta() : null);
                    if (SessionManager.haySesionActiva()) {
                        f.setIdUsuario(SessionManager.getUsuarioActual().getIdUsuario());
                    }
                    if (cajaAbiertaActual != null) {
                        f.setIdCierre(cajaAbiertaActual.getIdCierre());
                        f.setEstadoCaja("ABIERTA");
                    }
                    f.setActivo(esNuevo || existente.isActivo());
                    return f;
                }
                return null;
            });

            dialog.showAndWait().ifPresent(f -> {
                try {
                    if (esNuevo) {
                        int id = dao.insertar(f);
                        f.setIdFactura(id);
                        Servicio servicioInicial = (cmbTipoServicio != null) ? cmbTipoServicio.getValue() : null;
                        if (servicioInicial != null && !tiposItem.isEmpty()) {
                            BigDecimal precio = servicioInicial.getPrecio() != null ? servicioInicial.getPrecio() : BigDecimal.ZERO;
                            BigDecimal isv = precio.multiply(new BigDecimal("0.15")).setScale(2, RoundingMode.HALF_UP);
                            DetalleFactura d = new DetalleFactura();
                            d.setIdFactura(id);
                            d.setCantidad(BigDecimal.ONE);
                            d.setPrecioUnitario(precio);
                            d.setDescuento(BigDecimal.ZERO);
                            d.setImpuesto(isv);
                            d.setIdServicio(servicioInicial.getIdServicio());
                            d.setIdProducto(null);
                            int idTipoServicio = tiposItem.stream()
                                    .filter(ti -> ti.getNombre().toLowerCase().contains("serv"))
                                    .findFirst().orElse(tiposItem.getFirst()).getId();
                            d.setIdTipoItem(idTipoServicio);
                            dao.insertarDetalle(d);
                            f.setTipoServicio(servicioInicial.getNombreServicio());
                        }
                        cargar();
                        abrirDetalles(f);
                    } else {
                        dao.actualizar(f);
                        cargar();
                    }
                } catch (Exception ex) {
                    AlertUtil.sqlError("guardar factura", ex);
                }
            });
        } catch (Exception ex) {
            AlertUtil.sqlError("abrir formulario de factura", ex);
        }
    }

    private void abrirDetalles(Factura factura) {
        try {
            List<CatalogoItem> tiposItem = catalogoDAO.listar(CatalogoTipo.TIPO_ITEM, false);
            List<Servicio> servicios = servicioDAO.listar(false);
            List<Producto> productos = productoDAO.listar(false);

            Dialog<Void> dialog = new Dialog<>();
            AppIconUtil.configurarDialogo(dialog);
            dialog.setTitle("Detalles de Factura #" + factura.getIdFactura());
            dialog.getDialogPane().getButtonTypes().add(ButtonType.CLOSE);

            TableView<DetalleFactura> tbl = new TableView<>();
            tbl.setColumnResizePolicy(TableView.CONSTRAINED_RESIZE_POLICY_FLEX_LAST_COLUMN);
            tbl.setPrefHeight(220);

            TableColumn<DetalleFactura, String> cTipo = new TableColumn<>("Tipo");
            cTipo.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getTipoItemDescripcion()));
            cTipo.setMinWidth(85);
            cTipo.setPrefWidth(95);
            TableColumn<DetalleFactura, String> cItem = new TableColumn<>("Servicio / Producto");
            cItem.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getDescripcionItem()));
            cItem.setMinWidth(190);
            cItem.setPrefWidth(230);
            TableColumn<DetalleFactura, String> cCant = new TableColumn<>("Cant.");
            cCant.setCellValueFactory(d -> new SimpleStringProperty(
                    d.getValue().getCantidad() != null ? d.getValue().getCantidad().stripTrailingZeros().toPlainString() : "0"));
            cCant.setMinWidth(58);
            cCant.setMaxWidth(75);
            TableColumn<DetalleFactura, String> cPre = new TableColumn<>("Precio Unit.");
            cPre.setCellValueFactory(d -> new SimpleStringProperty("L. " + d.getValue().getPrecioUnitario()));
            cPre.setMinWidth(98);
            TableColumn<DetalleFactura, String> cImp = new TableColumn<>("ISV");
            cImp.setCellValueFactory(d -> new SimpleStringProperty("L. " + d.getValue().getImpuesto()));
            cImp.setMinWidth(88);
            TableColumn<DetalleFactura, String> cTot = new TableColumn<>("Total Línea");
            cTot.setCellValueFactory(d -> new SimpleStringProperty("L. " + d.getValue().getTotalLinea()));
            cTot.setMinWidth(105);
            tbl.getColumns().addAll(cTipo, cItem, cCant, cPre, cImp, cTot);

            ToggleGroup grp = new ToggleGroup();
            RadioButton rbServ = new RadioButton("Servicio");
            rbServ.setToggleGroup(grp);
            rbServ.setSelected(true);
            RadioButton rbProd = new RadioButton("Producto");
            rbProd.setToggleGroup(grp);

            ComboBox<Servicio> cmbServ = new ComboBox<>(FXCollections.observableArrayList(servicios));
            cmbServ.setMaxWidth(Double.MAX_VALUE);
            if (!servicios.isEmpty()) {
                cmbServ.getSelectionModel().selectFirst();
            }

            ComboBox<Producto> cmbProd = new ComboBox<>(FXCollections.observableArrayList(productos));
            cmbProd.setMaxWidth(Double.MAX_VALUE);
            cmbProd.setDisable(true);
            if (!productos.isEmpty()) {
                cmbProd.getSelectionModel().selectFirst();
            }

            TextField txtCant = new TextField("1");
            TextField txtPrecio = new TextField(!servicios.isEmpty() ? servicios.getFirst().getPrecio().toPlainString() : "0.00");
            TextField txtDesc = new TextField("0.00");

            rbServ.setOnAction(e -> {
                cmbServ.setDisable(false);
                cmbProd.setDisable(true);
                if (cmbServ.getValue() != null) {
                    txtPrecio.setText(cmbServ.getValue().getPrecio().toPlainString());
                }
            });
            rbProd.setOnAction(e -> {
                cmbServ.setDisable(true);
                cmbProd.setDisable(false);
                if (cmbProd.getValue() != null) {
                    txtPrecio.setText(cmbProd.getValue().getPrecioVenta().toPlainString());
                }
            });
            cmbServ.setOnAction(e -> {
                if (rbServ.isSelected() && cmbServ.getValue() != null) {
                    txtPrecio.setText(cmbServ.getValue().getPrecio().toPlainString());
                }
            });
            cmbProd.setOnAction(e -> {
                if (rbProd.isSelected() && cmbProd.getValue() != null) {
                    txtPrecio.setText(cmbProd.getValue().getPrecioVenta().toPlainString());
                }
            });

            Button btnAdd = new Button("Agregar Ítem (ISV 15%)");
            btnAdd.getStyleClass().add("btn-primary");
            Button btnQuitar = new Button("Quitar Seleccionado");
            btnQuitar.getStyleClass().add("btn-danger");
            Button btnImprimirDetalle = UiComponents.iconButton("Imprimir", IconFactory.PRINT, "#15803D", "btn-success");

            String estLower = factura.getEstadoFactura() != null ? factura.getEstadoFactura().toLowerCase() : "";
            boolean sinCajaActiva = (cajaAbiertaActual == null || !cajaAbiertaActual.estaAbierta());
            boolean cajaCerrada = factura.perteneceACajaCerrada() || factura.getIdCierre() == null;
            boolean soloLectura = !factura.isActivo() || estLower.contains("anulad") || estLower.contains("cancel")
                    || sinCajaActiva || cajaCerrada;
            btnAdd.setDisable(soloLectura);
            btnQuitar.setDisable(soloLectura);

            Runnable recargarDetalles = () -> {
                try {
                    tbl.setItems(FXCollections.observableArrayList(dao.listarDetalles(factura.getIdFactura())));
                    cargar();
                } catch (Exception ex) {
                    AlertUtil.sqlError("cargar detalles", ex);
                }
            };

            btnAdd.setOnAction(e -> {
                if (tiposItem.isEmpty()) {
                    AlertUtil.warning("Tipo de Ítem faltante", "Registra al menos un Tipo de Ítem (Servicio / Producto) en Mantenimiento.");
                    return;
                }
                BigDecimal cant;
                BigDecimal precio;
                BigDecimal desc;
                try {
                    cant = new BigDecimal(txtCant.getText().trim());
                    precio = new BigDecimal(txtPrecio.getText().trim());
                    desc = new BigDecimal(txtDesc.getText().trim());
                } catch (NumberFormatException nfe) {
                    AlertUtil.warning("Formato numérico", "Ingresa valores numéricos válidos para cantidad, precio y descuento.");
                    return;
                }

                if (cant.compareTo(BigDecimal.ZERO) <= 0) {
                    AlertUtil.warning("Cantidad inválida", "La cantidad debe ser mayor que cero.");
                    return;
                }
                if (precio.compareTo(BigDecimal.ZERO) < 0) {
                    AlertUtil.warning("Precio inválido", "El precio unitario no puede ser negativo.");
                    return;
                }
                BigDecimal subtotalLinea = cant.multiply(precio);
                if (desc.compareTo(BigDecimal.ZERO) < 0 || desc.compareTo(subtotalLinea) > 0) {
                    AlertUtil.warning("Descuento inválido", "El descuento debe estar entre L. 0.00 y el subtotal de la línea (L. " + subtotalLinea + ").");
                    return;
                }
                if (rbProd.isSelected() && cant.stripTrailingZeros().scale() > 0) {
                    AlertUtil.warning("Cantidad inválida", "La cantidad de productos debe ser un número entero.");
                    return;
                }

                try {
                    BigDecimal base = subtotalLinea.subtract(desc);
                    BigDecimal isv = base.multiply(new BigDecimal("0.15")).setScale(2, RoundingMode.HALF_UP);

                    DetalleFactura d = new DetalleFactura();
                    d.setIdFactura(factura.getIdFactura());
                    d.setCantidad(cant);
                    d.setPrecioUnitario(precio);
                    d.setDescuento(desc);
                    d.setImpuesto(isv);

                    if (rbServ.isSelected()) {
                        if (cmbServ.getValue() == null) {
                            AlertUtil.warning("Servicio requerido", "Selecciona un servicio activo.");
                            return;
                        }
                        d.setIdServicio(cmbServ.getValue().getIdServicio());
                        d.setIdProducto(null);
                        int idTipo = tiposItem.stream()
                                .filter(ti -> ti.getNombre().toLowerCase().contains("serv"))
                                .findFirst().orElse(tiposItem.getFirst()).getId();
                        d.setIdTipoItem(idTipo);
                    } else {
                        if (cmbProd.getValue() == null) {
                            AlertUtil.warning("Producto requerido", "Selecciona un producto activo.");
                            return;
                        }
                        d.setIdProducto(cmbProd.getValue().getIdProducto());
                        d.setIdServicio(null);
                        int idTipo = tiposItem.stream()
                                .filter(ti -> ti.getNombre().toLowerCase().contains("prod"))
                                .findFirst().orElse(tiposItem.getFirst()).getId();
                        d.setIdTipoItem(idTipo);
                    }

                    dao.insertarDetalle(d);
                    recargarDetalles.run();
                } catch (Exception ex) {
                    AlertUtil.sqlError("agregar detalle", ex);
                }
            });

            btnQuitar.setOnAction(e -> {
                DetalleFactura sel = tbl.getSelectionModel().getSelectedItem();
                if (sel == null) {
                    return;
                }
                try {
                    dao.eliminarDetalle(sel.getIdDetalleFactura());
                    recargarDetalles.run();
                } catch (Exception ex) {
                    AlertUtil.sqlError("quitar detalle", ex);
                }
            });

            btnImprimirDetalle.setOnAction(e -> {
                Factura actualizada = master.stream()
                        .filter(f -> f.getIdFactura() == factura.getIdFactura())
                        .findFirst()
                        .orElse(factura);
                FacturaImpresionDialog.mostrar(actualizada, dialog.getDialogPane().getScene() != null
                        ? dialog.getDialogPane().getScene().getWindow() : null);
            });

            recargarDetalles.run();

            VBox content = new VBox(12,
                    new HBox(16, rbServ, rbProd),
                    new HBox(10, UiComponents.labeledField("Servicio", cmbServ), UiComponents.labeledField("Producto", cmbProd)),
                    new HBox(10, UiComponents.labeledField("Cantidad *", txtCant), UiComponents.labeledField("Precio Unit. (L.) *", txtPrecio), UiComponents.labeledField("Descuento (L.)", txtDesc)),
                    new HBox(10, btnAdd, btnQuitar, btnImprimirDetalle),
                    tbl
            );
            if (soloLectura) {
                String msgSoloLectura = (sinCajaActiva || cajaCerrada)
                        ? "Esta factura pertenece a una caja cerrada o no hay una caja abierta activa; consulta en modo solo lectura."
                        : "Esta factura está inactiva o anulada; sus detalles son de solo lectura.";
                Label lblAviso = new Label(msgSoloLectura);
                lblAviso.setStyle("-fx-text-fill: #B45309; -fx-font-weight: 600;");
                content.getChildren().add(0, lblAviso);
            }
            content.setPadding(new Insets(14));
            content.setPrefWidth(760);
            dialog.getDialogPane().setContent(content);
            dialog.showAndWait();
        } catch (Exception ex) {
            AlertUtil.sqlError("gestionar detalles de factura", ex);
        }
    }
}
