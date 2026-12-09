package com.vetcare.controller;

import com.vetcare.config.AccessControl;
import com.vetcare.config.SessionManager;
import com.vetcare.dao.CierreCajaDAO;
import com.vetcare.dao.PersonalDAO;
import com.vetcare.model.CierreCaja;
import com.vetcare.model.Factura;
import com.vetcare.model.MovimientoCaja;
import com.vetcare.model.Usuario;
import com.vetcare.util.AlertUtil;
import com.vetcare.util.AppIconUtil;
import com.vetcare.util.IconFactory;
import com.vetcare.view.CierreCajaView;
import com.vetcare.view.FacturaImpresionDialog;
import com.vetcare.view.UiComponents;
import javafx.beans.property.SimpleIntegerProperty;
import javafx.beans.property.SimpleStringProperty;
import javafx.collections.FXCollections;
import javafx.geometry.Insets;
import javafx.geometry.Pos;
import javafx.scene.control.Button;
import javafx.scene.control.ButtonBar;
import javafx.scene.control.ButtonType;
import javafx.scene.control.ComboBox;
import javafx.scene.control.Dialog;
import javafx.scene.control.Label;
import javafx.scene.control.TableColumn;
import javafx.scene.control.TableView;
import javafx.scene.control.TextArea;
import javafx.scene.control.TextField;
import javafx.scene.layout.HBox;
import javafx.scene.layout.Priority;
import javafx.scene.layout.Region;
import javafx.scene.layout.VBox;
import javafx.stage.FileChooser;

import java.io.File;
import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.Optional;
import javafx.scene.Node;
import javafx.scene.Scene;

public class CierreCajaController {

    private static final DateTimeFormatter FMT = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");

    private final CierreCajaView view;
    private final CierreCajaDAO dao = new CierreCajaDAO();
    private final PersonalDAO personalDAO = new PersonalDAO();
    private CierreCaja cierreAbiertoActual;

    public CierreCajaController(CierreCajaView view) {
        this.view = view;

        // Corrección de cierres cerrados es exclusiva del Administrador
        boolean esAdmin = AccessControl.isAdmin();
        view.getBtnCorregirAdmin().setVisible(esAdmin);
        view.getBtnCorregirAdmin().setManaged(esAdmin);

        cargarUsuariosFiltro();
        bindEvents();
        cargarTodo();
    }

    private void cargarUsuariosFiltro() {
        try {
            List<Usuario> usuarios = personalDAO.listarUsuarios(true);
            view.getCmbUsuarioFiltro().getItems().clear();
            view.getCmbUsuarioFiltro().getItems().add(null);
            view.getCmbUsuarioFiltro().getItems().addAll(usuarios);
            view.getCmbUsuarioFiltro().setCellFactory(lv -> new javafx.scene.control.ListCell<>() {
                @Override
                protected void updateItem(Usuario u, boolean empty) {
                    super.updateItem(u, empty);
                    setText(empty || u == null ? "Todos los usuarios" : u.getNombreUsuario() + " - " + u.getNombreEmpleado());
                }
            });
            view.getCmbUsuarioFiltro().setButtonCell(new javafx.scene.control.ListCell<>() {
                @Override
                protected void updateItem(Usuario u, boolean empty) {
                    super.updateItem(u, empty);
                    setText(empty || u == null ? "Todos los usuarios" : u.getNombreUsuario());
                }
            });
        } catch (Exception ignored) {
        }
    }

    private void bindEvents() {
        view.getBtnRefrescar().setOnAction(e -> cargarTodo());
        view.getBtnAbrirCaja().setOnAction(e -> abrirCaja());
        view.getBtnMovimiento().setOnAction(e -> registrarMovimiento());
        view.getBtnCerrarCaja().setOnAction(e -> cerrarCaja());
        view.getBtnFiltrar().setOnAction(e -> cargarHistorial());
        view.getBtnLimpiarFiltros().setOnAction(e -> {
            view.getDpDesde().setValue(null);
            view.getDpHasta().setValue(null);
            view.getCmbUsuarioFiltro().setValue(null);
            cargarHistorial();
        });
        view.getBtnVerFacturas().setOnAction(e -> verFacturasDelCierre());
        view.getBtnVerMovimientos().setOnAction(e -> verMovimientosDelCierre());
        view.getBtnComprobante().setOnAction(e -> generarComprobante());
        view.getBtnCorregirAdmin().setOnAction(e -> corregirCierreAdmin());
    }

    public void cargarTodo() {
        cargarCajaAbierta();
        cargarHistorial();
    }

    private void cargarCajaAbierta() {
        try {
            Optional<CierreCaja> opt = dao.obtenerAbierto();
            cierreAbiertoActual = opt.orElse(null);

            if (cierreAbiertoActual != null) {
                view.getLblEstadoActual().setText("CAJA ABIERTA #" + cierreAbiertoActual.getIdCierre());
                view.getLblEstadoActual().getStyleClass().setAll("pill-active");
                view.getLblResumenTurno().setText(
                        "Responsable: " + cierreAbiertoActual.getNombreResponsable()
                        + " · Apertura: " + (cierreAbiertoActual.getFechaApertura() != null ? FMT.format(cierreAbiertoActual.getFechaApertura()) : "-")
                );
                view.getLblSaldoInicial().setText("L. " + cierreAbiertoActual.getSaldoInicial());
                view.getLblIngresosDia().setText("L. " + cierreAbiertoActual.getTotalIngresos());
                view.getLblDesglosePagos().setText(
                        "Efectivo: L. " + cierreAbiertoActual.getIngresosEfectivo()
                        + " · Tarjeta: L. " + cierreAbiertoActual.getIngresosTarjeta()
                        + " · Transf.: L. " + cierreAbiertoActual.getIngresosTransferencia()
                        + " · Otros: L. " + cierreAbiertoActual.getIngresosOtros()
                );
                view.getLblFacturasResumen().setText(
                        cierreAbiertoActual.getTotalFacturas() + " emitidas ("
                        + cierreAbiertoActual.getFacturasPagadas() + " pagadas · "
                        + cierreAbiertoActual.getFacturasPendientes() + " pendientes · "
                        + cierreAbiertoActual.getFacturasAnuladas() + " anuladas)"
                );
                view.getLblMovimientosResumen().setText(
                        "Entradas: L. " + cierreAbiertoActual.getEntradasEfectivo()
                        + " · Salidas: L. " + cierreAbiertoActual.getSalidasEfectivo()
                );
                view.getLblEfectivoEsperado().setText("L. " + cierreAbiertoActual.getEfectivoEsperado());

                view.getBtnAbrirCaja().setDisable(true);
                view.getBtnMovimiento().setDisable(false);
                view.getBtnCerrarCaja().setDisable(false);
            } else {
                view.getLblEstadoActual().setText("CAJA CERRADA");
                view.getLblEstadoActual().getStyleClass().setAll("pill-inactive");
                view.getLblResumenTurno().setText("No hay una jornada de caja abierta. Presiona «Abrir Caja» para iniciar.");
                view.getLblSaldoInicial().setText("L. 0.00");
                view.getLblIngresosDia().setText("L. 0.00");
                view.getLblDesglosePagos().setText("Efectivo: L. 0.00 · Tarjeta: L. 0.00 · Transf.: L. 0.00 · Otros: L. 0.00");
                view.getLblFacturasResumen().setText("0 emitidas (0 pagadas · 0 pendientes · 0 anuladas)");
                view.getLblMovimientosResumen().setText("Entradas: L. 0.00 · Salidas: L. 0.00");
                view.getLblEfectivoEsperado().setText("L. 0.00");

                view.getBtnAbrirCaja().setDisable(false);
                view.getBtnMovimiento().setDisable(true);
                view.getBtnCerrarCaja().setDisable(true);
            }
        } catch (Exception ex) {
            AlertUtil.sqlError("consultar el estado de caja", ex);
        }
    }

    private void cargarHistorial() {
        try {
            Usuario uSel = view.getCmbUsuarioFiltro().getValue();
            Long idUsr = uSel != null ? uSel.getIdUsuario() : null;
            List<CierreCaja> lista = dao.listarHistorial(view.getDpDesde().getValue(), view.getDpHasta().getValue(), idUsr);
            view.getTablaHistorial().setItems(FXCollections.observableArrayList(lista));
        } catch (Exception ex) {
            AlertUtil.sqlError("cargar el historial de cierres", ex);
        }
    }

    private void abrirCaja() {
        mostrarDialogoApertura(view.getScene(), dao).ifPresent(idCierre -> cargarTodo());
    }

    /**
     * Diálogo reutilizable de Apertura de Caja (usado desde Cierre de Caja y
     * Facturación). Registra: ID (automático), Usuario responsable, Fecha/hora
     * de apertura, Saldo inicial, Observaciones y Estado: ABIERTA.
     */
    public static Optional<Integer> mostrarDialogoApertura(Scene ownerScene, CierreCajaDAO cierreDAO) {
        if (!SessionManager.haySesionActiva()) {
            AlertUtil.warning("Sesión requerida", "Debes iniciar sesión para abrir una caja.");
            return Optional.empty();
        }
        var usr = SessionManager.getUsuarioActual();
        try {
            if (cierreDAO.tieneCajaAbierta(usr.getIdUsuario())) {
                AlertUtil.warning("Caja ya abierta",
                        "Ya tienes una apertura de caja activa. Cierra tu caja actual antes de abrir una nueva.");
                return Optional.empty();
            }
        } catch (Exception ex) {
            AlertUtil.sqlError("verificar apertura de caja", ex);
            return Optional.empty();
        }

        Dialog<String[]> dlg = new Dialog<>();
        AppIconUtil.configurarDialogo(dlg, ownerScene != null ? ownerScene.getWindow() : null);
        dlg.setTitle("Apertura de Caja");
        dlg.setHeaderText("Inicia tu jornada de caja registrando el fondo inicial en efectivo.");
        dlg.getDialogPane().setStyle("-fx-background-color: #FFFFFF;");

        ButtonType btnOk = new ButtonType("Abrir caja", ButtonBar.ButtonData.OK_DONE);
        ButtonType btnCancel = new ButtonType("Cancelar", ButtonBar.ButtonData.CANCEL_CLOSE);
        dlg.getDialogPane().getButtonTypes().addAll(btnOk, btnCancel);

        String estiloReadOnly = "-fx-background-color: #F0FDFA; -fx-border-color: #99F6E4; "
                + "-fx-border-radius: 8; -fx-background-radius: 8; "
                + "-fx-text-fill: #0D3538; -fx-font-weight: bold;";

        TextField txtIdCaja = new TextField("Automático al confirmar");
        txtIdCaja.setEditable(false);
        txtIdCaja.setFocusTraversable(false);
        txtIdCaja.setStyle(estiloReadOnly);

        TextField txtResponsable = new TextField(usr.getNombreCompleto() + " (" + usr.getNombreUsuario() + ")");
        txtResponsable.setEditable(false);
        txtResponsable.setFocusTraversable(false);
        txtResponsable.setStyle(estiloReadOnly);

        TextField txtFechaApertura = new TextField(FMT.format(LocalDateTime.now()));
        txtFechaApertura.setEditable(false);
        txtFechaApertura.setFocusTraversable(false);
        txtFechaApertura.setStyle(estiloReadOnly);

        TextField txtEstado = new TextField("ABIERTA");
        txtEstado.setEditable(false);
        txtEstado.setFocusTraversable(false);
        txtEstado.setStyle("-fx-background-color: #DCFCE7; -fx-border-color: #86EFAC; "
                + "-fx-border-radius: 8; -fx-background-radius: 8; "
                + "-fx-text-fill: #15803D; -fx-font-weight: bold;");

        TextField txtSaldo = new TextField("0.00");
        txtSaldo.setPromptText("Ej. 500.00");

        TextArea txtObs = new TextArea();
        txtObs.setPrefRowCount(2);
        txtObs.setPromptText("Observaciones opcionales de apertura");

        VBox content = new VBox(10,
                new HBox(10,
                        UiComponents.labeledField("ID de Caja", txtIdCaja),
                        UiComponents.labeledField("Estado", txtEstado)),
                UiComponents.labeledField("Usuario responsable", txtResponsable),
                UiComponents.labeledField("Fecha y hora de apertura", txtFechaApertura),
                UiComponents.labeledField("Saldo inicial en efectivo (L.) *", txtSaldo),
                UiComponents.labeledField("Observaciones", txtObs)
        );
        content.setPadding(new Insets(14));
        content.setPrefWidth(440);
        content.setStyle("-fx-background-color: #FFFFFF;");
        dlg.getDialogPane().setContent(content);

        Node okNode = dlg.getDialogPane().lookupButton(btnOk);
        if (okNode instanceof Button b) {
            b.getStyleClass().add("btn-primary");
        }
        Node cancelNode = dlg.getDialogPane().lookupButton(btnCancel);
        if (cancelNode instanceof Button b) {
            b.getStyleClass().add("btn-secondary");
        }

        dlg.setResultConverter(b -> b == btnOk ? new String[]{txtSaldo.getText().trim(), txtObs.getText().trim()} : null);
        Optional<String[]> res = dlg.showAndWait();
        if (res.isEmpty()) {
            return Optional.empty();
        }
        String[] vals = res.get();
        try {
            BigDecimal saldo = new BigDecimal(vals[0]);
            if (saldo.compareTo(BigDecimal.ZERO) < 0) {
                AlertUtil.warning("Monto inválido", "El saldo inicial no puede ser negativo.");
                return Optional.empty();
            }
            int idCierre = cierreDAO.abrirCaja(usr.getIdUsuario(), saldo, vals[1]);
            AlertUtil.info("Caja abierta", "Se abrió la caja #" + idCierre + " con saldo inicial L. " + saldo);
            return Optional.of(idCierre);
        } catch (NumberFormatException nfe) {
            AlertUtil.warning("Formato numérico", "Ingresa un saldo inicial válido (ej. 500.00).");
            return Optional.empty();
        } catch (Exception ex) {
            AlertUtil.sqlError("abrir la caja", ex);
            return Optional.empty();
        }
    }

    private void registrarMovimiento() {
        if (cierreAbiertoActual == null || !cierreAbiertoActual.estaAbierta()) {
            AlertUtil.warning("Caja cerrada", "Debes abrir la caja antes de registrar movimientos de efectivo.");
            return;
        }

        Dialog<String[]> dlg = new Dialog<>();
        AppIconUtil.configurarDialogo(dlg);
        dlg.setTitle("Movimiento de Efectivo Autorizado");
        dlg.setHeaderText("Caja #" + cierreAbiertoActual.getIdCierre() + " · Registra una entrada o salida de efectivo");
        ButtonType btnOk = new ButtonType("Registrar", ButtonBar.ButtonData.OK_DONE);
        dlg.getDialogPane().getButtonTypes().addAll(btnOk, ButtonType.CANCEL);

        ComboBox<String> cmbTipo = new ComboBox<>(FXCollections.observableArrayList("ENTRADA", "SALIDA"));
        cmbTipo.getSelectionModel().selectFirst();
        cmbTipo.setMaxWidth(Double.MAX_VALUE);

        TextField txtMonto = new TextField();
        txtMonto.setPromptText("Ej. 250.00");
        TextField txtMotivo = new TextField();
        txtMotivo.setPromptText("Ej. Compra de insumos menores / Reposición de cambio");

        VBox content = new VBox(10,
                UiComponents.labeledField("Tipo de movimiento *", cmbTipo),
                UiComponents.labeledField("Monto (L.) *", txtMonto),
                UiComponents.labeledField("Motivo autorizado *", txtMotivo)
        );
        content.setPadding(new Insets(14));
        content.setPrefWidth(410);
        dlg.getDialogPane().setContent(content);

        dlg.setResultConverter(b -> b == btnOk
                ? new String[]{cmbTipo.getValue(), txtMonto.getText().trim(), txtMotivo.getText().trim()}
                : null);

        dlg.showAndWait().ifPresent(vals -> {
            try {
                BigDecimal monto = new BigDecimal(vals[1]);
                long idUsr = SessionManager.getUsuarioActual().getIdUsuario();
                dao.registrarMovimiento(cierreAbiertoActual.getIdCierre(), vals[0], monto, vals[2], idUsr);
                cargarTodo();
            } catch (NumberFormatException nfe) {
                AlertUtil.warning("Formato numérico", "Ingresa un monto numérico válido mayor a cero.");
            } catch (Exception ex) {
                AlertUtil.sqlError("registrar movimiento de caja", ex);
            }
        });
    }

    private void cerrarCaja() {
        cargarCajaAbierta();
        if (cierreAbiertoActual == null || !cierreAbiertoActual.estaAbierta()) {
            AlertUtil.warning("Sin caja abierta", "No hay ninguna caja abierta para cerrar.");
            return;
        }

        CierreCaja snap = cierreAbiertoActual;
        Dialog<String[]> dlg = new Dialog<>();
        AppIconUtil.configurarDialogo(dlg);
        dlg.setTitle("Cerrar Caja #" + snap.getIdCierre());
        dlg.setHeaderText("Arqueo definitivo de jornada · Efectivo esperado: L. " + snap.getEfectivoEsperado());
        ButtonType btnCerrar = new ButtonType("Continuar al Cierre", ButtonBar.ButtonData.OK_DONE);
        dlg.getDialogPane().getButtonTypes().addAll(btnCerrar, ButtonType.CANCEL);

        Label lblResumen = new Label(
                "Saldo inicial: L. " + snap.getSaldoInicial()
                + "\nIngresos pagados (Total): L. " + snap.getTotalIngresos()
                + "\n  • Efectivo: L. " + snap.getIngresosEfectivo()
                + " | Tarjeta: L. " + snap.getIngresosTarjeta()
                + " | Transferencia: L. " + snap.getIngresosTransferencia()
                + " | Otros: L. " + snap.getIngresosOtros()
                + "\nMovimientos efectivo: +L. " + snap.getEntradasEfectivo() + " / -L. " + snap.getSalidasEfectivo()
                + "\nFacturas: " + snap.getFacturasPagadas() + " pagadas, "
                + snap.getFacturasPendientes() + " pendientes (no sumadas), "
                + snap.getFacturasAnuladas() + " anuladas."
        );
        lblResumen.setStyle("-fx-background-color: #F0FDFA; -fx-padding: 10; -fx-background-radius: 8; -fx-border-color: #99F6E4; -fx-border-radius: 8;");

        TextField txtContado = new TextField(snap.getEfectivoEsperado().toPlainString());
        Label lblDifVivo = new Label("Diferencia estimada: L. 0.00 (Cuadrado)");
        lblDifVivo.setStyle("-fx-font-weight: bold; -fx-text-fill: #15803D;");

        txtContado.textProperty().addListener((o, ov, nv) -> {
            try {
                BigDecimal contado = new BigDecimal(nv.trim());
                BigDecimal dif = contado.subtract(snap.getEfectivoEsperado());
                int cmp = dif.compareTo(BigDecimal.ZERO);
                if (cmp == 0) {
                    lblDifVivo.setText("Diferencia estimada: L. 0.00 (Cuadrado)");
                    lblDifVivo.setStyle("-fx-font-weight: bold; -fx-text-fill: #15803D;");
                } else if (cmp > 0) {
                    lblDifVivo.setText("Diferencia estimada: +L. " + dif + " (Sobrante)");
                    lblDifVivo.setStyle("-fx-font-weight: bold; -fx-text-fill: #0284C7;");
                } else {
                    lblDifVivo.setText("Diferencia estimada: -L. " + dif.abs() + " (Faltante)");
                    lblDifVivo.setStyle("-fx-font-weight: bold; -fx-text-fill: #DC2626;");
                }
            } catch (Exception ignored) {
                lblDifVivo.setText("Ingresa un monto válido");
            }
        });

        TextArea txtObs = new TextArea(snap.getObservaciones() != null ? snap.getObservaciones() : "");
        txtObs.setPrefRowCount(2);

        VBox content = new VBox(10,
                lblResumen,
                UiComponents.labeledField("Efectivo contado al finalizar la jornada (L.) *", txtContado),
                lblDifVivo,
                UiComponents.labeledField("Observaciones de cierre", txtObs)
        );
        content.setPadding(new Insets(14));
        content.setPrefWidth(520);
        dlg.getDialogPane().setContent(content);

        dlg.setResultConverter(b -> b == btnCerrar ? new String[]{txtContado.getText().trim(), txtObs.getText().trim()} : null);
        dlg.showAndWait().ifPresent(vals -> {
            try {
                BigDecimal contado = new BigDecimal(vals[0]);
                BigDecimal dif = contado.subtract(snap.getEfectivoEsperado());
                String estadoDif = dif.compareTo(BigDecimal.ZERO) == 0 ? "Cuadrado"
                        : (dif.compareTo(BigDecimal.ZERO) > 0 ? "Sobrante +L. " + dif : "Faltante -L. " + dif.abs());

                boolean confirmado = AlertUtil.confirm(
                        "Confirmar Cierre Definitivo",
                        "¿Confirmas el cierre definitivo de la Caja #" + snap.getIdCierre() + "?\n\n"
                        + "Efectivo esperado: L. " + snap.getEfectivoEsperado() + "\n"
                        + "Efectivo contado: L. " + contado + "\n"
                        + "Resultado: " + estadoDif + "\n\n"
                        + "Una vez cerrada, no se podrán registrar nuevos movimientos ni editar directamente."
                );
                if (!confirmado) {
                    return;
                }

                dao.cerrarCaja(snap.getIdCierre(), contado, vals[1]);
                AlertUtil.info("Caja cerrada", "El cierre de caja #" + snap.getIdCierre() + " fue registrado correctamente.");
                cargarTodo();
            } catch (NumberFormatException nfe) {
                AlertUtil.warning("Formato numérico", "Ingresa un monto numérico válido para el efectivo contado.");
            } catch (Exception ex) {
                AlertUtil.sqlError("cerrar la caja", ex);
            }
        });
    }

    private CierreCaja obtenerCierreSeleccionadoOActual() {
        CierreCaja sel = view.getTablaHistorial().getSelectionModel().getSelectedItem();
        if (sel != null) {
            return sel;
        }
        if (cierreAbiertoActual != null) {
            return cierreAbiertoActual;
        }
        AlertUtil.warning("Selección requerida", "Selecciona un cierre de caja de la tabla de historial.");
        return null;
    }

    private void verFacturasDelCierre() {
        CierreCaja cierre = obtenerCierreSeleccionadoOActual();
        if (cierre == null) {
            return;
        }
        try {
            List<Factura> facturas = dao.listarFacturasDelCierre(cierre.getIdCierre());
            Dialog<Void> dlg = new Dialog<>();
            AppIconUtil.configurarDialogo(dlg);
            dlg.setTitle("Facturas del Cierre #" + cierre.getIdCierre());
            dlg.getDialogPane().getButtonTypes().add(ButtonType.CLOSE);

            TableView<Factura> tbl = new TableView<>(FXCollections.observableArrayList(facturas));
            tbl.setColumnResizePolicy(TableView.CONSTRAINED_RESIZE_POLICY_FLEX_LAST_COLUMN);
            tbl.setPrefSize(720, 320);

            TableColumn<Factura, String> cTipo = new TableColumn<>("Tipo de servicio");
            cTipo.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getTipoServicio()));
            TableColumn<Factura, Number> cId = new TableColumn<>("No.");
            cId.setCellValueFactory(d -> new SimpleIntegerProperty(d.getValue().getIdFactura()));
            cId.setMaxWidth(60);
            TableColumn<Factura, String> cCli = new TableColumn<>("Cliente");
            cCli.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombreCliente()));
            TableColumn<Factura, String> cPago = new TableColumn<>("Método");
            cPago.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getMetodoPago()));
            TableColumn<Factura, String> cTot = new TableColumn<>("Total");
            cTot.setCellValueFactory(d -> new SimpleStringProperty("L. " + d.getValue().getTotal()));
            TableColumn<Factura, String> cEst = new TableColumn<>("Estado");
            cEst.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getEstadoFactura()));

            tbl.getColumns().addAll(cTipo, cId, cCli, cPago, cTot, cEst);

            Button btnImprimirFactura = UiComponents.iconButton("Imprimir", IconFactory.PRINT, "#15803D", "btn-success");
            btnImprimirFactura.setOnAction(e -> {
                Factura sel = tbl.getSelectionModel().getSelectedItem();
                if (sel == null) {
                    AlertUtil.warning("Selección", "Selecciona una factura de la tabla para imprimir.");
                    return;
                }
                FacturaImpresionDialog.mostrar(sel, dlg.getDialogPane().getScene() != null
                        ? dlg.getDialogPane().getScene().getWindow() : null);
            });

            Label lblTotal = new Label("Total de facturas encontradas en el período del cierre: " + facturas.size());
            Region spacer = new Region();
            HBox.setHgrow(spacer, Priority.ALWAYS);
            HBox topBar = new HBox(10, lblTotal, spacer, btnImprimirFactura);
            topBar.setAlignment(Pos.CENTER_LEFT);

            VBox box = new VBox(10, topBar, tbl);
            box.setPadding(new Insets(12));
            dlg.getDialogPane().setContent(box);
            dlg.showAndWait();
        } catch (Exception ex) {
            AlertUtil.sqlError("consultar facturas del cierre", ex);
        }
    }

    private void verMovimientosDelCierre() {
        CierreCaja cierre = obtenerCierreSeleccionadoOActual();
        if (cierre == null) {
            return;
        }
        try {
            List<MovimientoCaja> movs = dao.listarMovimientos(cierre.getIdCierre());
            Dialog<Void> dlg = new Dialog<>();
            AppIconUtil.configurarDialogo(dlg);
            dlg.setTitle("Movimientos de Efectivo - Cierre #" + cierre.getIdCierre());
            dlg.getDialogPane().getButtonTypes().add(ButtonType.CLOSE);

            TableView<MovimientoCaja> tbl = new TableView<>(FXCollections.observableArrayList(movs));
            tbl.setColumnResizePolicy(TableView.CONSTRAINED_RESIZE_POLICY_FLEX_LAST_COLUMN);
            tbl.setPrefSize(620, 260);

            TableColumn<MovimientoCaja, Number> cId = new TableColumn<>("ID");
            cId.setCellValueFactory(d -> new SimpleIntegerProperty(d.getValue().getIdMovimiento()));
            cId.setMaxWidth(60);
            TableColumn<MovimientoCaja, String> cTipo = new TableColumn<>("Tipo");
            cTipo.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getTipoMovimiento()));
            TableColumn<MovimientoCaja, String> cMonto = new TableColumn<>("Monto");
            cMonto.setCellValueFactory(d -> new SimpleStringProperty("L. " + d.getValue().getMonto()));
            TableColumn<MovimientoCaja, String> cMot = new TableColumn<>("Motivo");
            cMot.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getMotivo()));
            TableColumn<MovimientoCaja, String> cUsr = new TableColumn<>("Usuario");
            cUsr.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombreUsuario()));

            tbl.getColumns().addAll(cId, cTipo, cMonto, cMot, cUsr);
            VBox box = new VBox(8, tbl);
            box.setPadding(new Insets(12));
            dlg.getDialogPane().setContent(box);
            dlg.showAndWait();
        } catch (Exception ex) {
            AlertUtil.sqlError("consultar movimientos", ex);
        }
    }

    private void generarComprobante() {
        CierreCaja c = obtenerCierreSeleccionadoOActual();
        if (c == null) {
            return;
        }

        String reporte = construirTextoComprobante(c);
        Dialog<Void> dlg = new Dialog<>();
        AppIconUtil.configurarDialogo(dlg);
        dlg.setTitle("Comprobante de Cierre de Caja #" + c.getIdCierre());
        dlg.getDialogPane().getButtonTypes().add(ButtonType.CLOSE);

        TextArea txt = new TextArea(reporte);
        txt.setEditable(false);
        txt.setStyle("-fx-font-family: 'Consolas', 'Courier New', monospace; -fx-font-size: 12px;");
        txt.setPrefSize(560, 420);

        Button btnExportar = new Button("Exportar comprobante (.txt)");
        btnExportar.getStyleClass().add("btn-primary");
        btnExportar.setOnAction(e -> {
            FileChooser chooser = new FileChooser();
            chooser.setTitle("Guardar comprobante de cierre");
            chooser.setInitialFileName("comprobante_cierre_" + c.getIdCierre() + ".txt");
            chooser.getExtensionFilters().add(new FileChooser.ExtensionFilter("Archivo de texto (*.txt)", "*.txt"));
            File destino = chooser.showSaveDialog(dlg.getDialogPane().getScene().getWindow());
            if (destino != null) {
                try {
                    Files.writeString(destino.toPath(), reporte, StandardCharsets.UTF_8);
                    AlertUtil.info("Comprobante guardado", "Archivo exportado en:\n" + destino.getAbsolutePath());
                } catch (Exception ex) {
                    AlertUtil.error("Error al exportar", ex.getMessage());
                }
            }
        });

        VBox content = new VBox(10, txt, new HBox(btnExportar));
        content.setPadding(new Insets(12));
        dlg.getDialogPane().setContent(content);
        dlg.showAndWait();
    }

    private String construirTextoComprobante(CierreCaja c) {
        String difStr = "-";
        if (c.getDiferencia() != null) {
            int cmp = c.getDiferencia().compareTo(BigDecimal.ZERO);
            difStr = cmp == 0 ? "L. 0.00 (CUADRADO)"
                    : (cmp > 0 ? "+L. " + c.getDiferencia() + " (SOBRANTE)" : "-L. " + c.getDiferencia().abs() + " (FALTANTE)");
        }
        return "======================================================\n"
                + "         VET-CARE · COMPROBANTE DE CIERRE DE CAJA     \n"
                + "======================================================\n"
                + "ID Cierre        : #" + c.getIdCierre() + "\n"
                + "Estado           : " + c.getEstadoCaja() + "\n"
                + "Responsable      : " + c.getNombreResponsable() + " (" + c.getNombreUsuario() + ")\n"
                + "Fecha Apertura   : " + (c.getFechaApertura() != null ? FMT.format(c.getFechaApertura()) : "-") + "\n"
                + "Fecha Cierre     : " + (c.getFechaCierre() != null ? FMT.format(c.getFechaCierre()) : "En curso") + "\n"
                + "------------------------------------------------------\n"
                + "RESUMEN DE FACTURAS\n"
                + "  Emitidas       : " + c.getTotalFacturas() + "\n"
                + "  Pagadas        : " + c.getFacturasPagadas() + "\n"
                + "  Pendientes     : " + c.getFacturasPendientes() + " (no contabilizadas como ingreso)\n"
                + "  Anuladas       : " + c.getFacturasAnuladas() + "\n"
                + "------------------------------------------------------\n"
                + "INGRESOS RECIBIDOS (SOLO FACTURAS PAGADAS)\n"
                + "  Efectivo       : L. " + c.getIngresosEfectivo() + "\n"
                + "  Tarjeta        : L. " + c.getIngresosTarjeta() + "\n"
                + "  Transferencia  : L. " + c.getIngresosTransferencia() + "\n"
                + "  Otros métodos  : L. " + c.getIngresosOtros() + "\n"
                + "  TOTAL INGRESOS : L. " + c.getTotalIngresos() + "\n"
                + "------------------------------------------------------\n"
                + "ARQUEO DE EFECTIVO\n"
                + "  Saldo inicial  : L. " + c.getSaldoInicial() + "\n"
                + "  + Efectivo fac.: L. " + c.getIngresosEfectivo() + "\n"
                + "  + Entradas aut.: L. " + c.getEntradasEfectivo() + "\n"
                + "  - Salidas aut. : L. " + c.getSalidasEfectivo() + "\n"
                + "  ESPERADO CAJA  : L. " + c.getEfectivoEsperado() + "\n"
                + "  CONTADO CAJA   : " + (c.getEfectivoContado() != null ? "L. " + c.getEfectivoContado() : "-") + "\n"
                + "  DIFERENCIA     : " + difStr + "\n"
                + "------------------------------------------------------\n"
                + "Observaciones    : " + (c.getObservaciones() != null ? c.getObservaciones() : "Ninguna") + "\n"
                + "======================================================\n";
    }

    private void corregirCierreAdmin() {
        if (!AccessControl.isAdmin()) {
            AlertUtil.warning("Acceso denegado", "Solo un Administrador puede autorizar correcciones sobre cierres cerrados.");
            return;
        }
        CierreCaja sel = view.getTablaHistorial().getSelectionModel().getSelectedItem();
        if (sel == null) {
            AlertUtil.warning("Selección", "Selecciona un cierre ya CERRADO del historial.");
            return;
        }
        if (sel.estaAbierta()) {
            AlertUtil.warning("Caja abierta", "Esta caja sigue abierta; ciérrala primero.");
            return;
        }

        Dialog<String[]> dlg = new Dialog<>();
        AppIconUtil.configurarDialogo(dlg);
        dlg.setTitle("Corrección Autorizada de Cierre #" + sel.getIdCierre());
        dlg.setHeaderText("Se registrará auditoría administrativa en correccion_cierre_caja.");
        ButtonType btnOk = new ButtonType("Aplicar Corrección", ButtonBar.ButtonData.OK_DONE);
        dlg.getDialogPane().getButtonTypes().addAll(btnOk, ButtonType.CANCEL);

        TextField txtNuevoContado = new TextField(sel.getEfectivoContado() != null ? sel.getEfectivoContado().toPlainString() : "0.00");
        TextArea txtMotivo = new TextArea();
        txtMotivo.setPrefRowCount(3);
        txtMotivo.setPromptText("Motivo detallado de la corrección autorizada");

        VBox content = new VBox(10,
                UiComponents.labeledField("Nuevo efectivo contado (L.) *", txtNuevoContado),
                UiComponents.labeledField("Motivo autorizado *", txtMotivo)
        );
        content.setPadding(new Insets(14));
        content.setPrefWidth(420);
        dlg.getDialogPane().setContent(content);

        dlg.setResultConverter(b -> b == btnOk ? new String[]{txtNuevoContado.getText().trim(), txtMotivo.getText().trim()} : null);
        dlg.showAndWait().ifPresent(vals -> {
            try {
                BigDecimal nuevo = new BigDecimal(vals[0]);
                long idAdmin = SessionManager.getUsuarioActual().getIdUsuario();
                dao.corregirCierreAdmin(sel.getIdCierre(), idAdmin, nuevo, vals[1]);
                AlertUtil.info("Corrección registrada", "Se aplicó la corrección auditada al cierre #" + sel.getIdCierre() + ".");
                cargarTodo();
            } catch (NumberFormatException nfe) {
                AlertUtil.warning("Formato numérico", "Ingresa un monto numérico válido.");
            } catch (Exception ex) {
                AlertUtil.sqlError("corregir el cierre de caja", ex);
            }
        });
    }
}
