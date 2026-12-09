package com.vetcare.view;

import com.vetcare.model.Factura;
import com.vetcare.util.IconFactory;
import javafx.beans.property.SimpleBooleanProperty;
import javafx.beans.property.SimpleIntegerProperty;
import javafx.beans.property.SimpleStringProperty;
import javafx.geometry.Insets;
import javafx.geometry.Pos;
import javafx.scene.control.Button;
import javafx.scene.control.CheckBox;
import javafx.scene.control.Label;
import javafx.scene.control.TableCell;
import javafx.scene.control.TableColumn;
import javafx.scene.control.TableView;
import javafx.scene.control.TextField;
import javafx.scene.layout.HBox;
import javafx.scene.layout.Priority;
import javafx.scene.layout.Region;
import javafx.scene.layout.VBox;

import java.time.format.DateTimeFormatter;

public class FacturaView extends VBox {

    private static final DateTimeFormatter FMT = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm");

    private final TextField txtBuscar = new TextField();
    private final CheckBox chkInactivos = new CheckBox("Mostrar inactivas");
    private final Button btnNuevo;
    private final Button btnCierreCaja;
    private final Button btnAbrirCajaDirecto;
    private final Button btnDetalles;
    private final Button btnImprimir;
    private final Button btnEditar;
    private final Button btnEliminar;
    private final Button btnRestaurar;
    private final Button btnRefrescar;
    private final HBox bannerCaja = new HBox(12);
    private final Label lblPillCaja = new Label("CAJA CERRADA");
    private final Label lblMensajeCaja = new Label("No puedes realizar operaciones de facturación sin haber realizado la apertura de caja");
    private final TableView<Factura> tabla = new TableView<>();

    public FacturaView() {
        setSpacing(16);
        setPadding(new Insets(24, 28, 24, 28));
        getStyleClass().add("content-area");

        btnNuevo = UiComponents.iconButton("Nueva Factura", IconFactory.PLUS, "#FFFFFF", "btn-primary");
        btnCierreCaja = UiComponents.iconButton("Cierre de Caja", IconFactory.MONEY, "#FFFFFF", "btn-info");
        btnAbrirCajaDirecto = UiComponents.iconButton("Abrir caja", IconFactory.LOCK, "#FFFFFF", "btn-primary");
        btnDetalles = UiComponents.iconButton("Detalles / Ítems", IconFactory.INVOICE, "#FFFFFF", "btn-info");
        btnImprimir = UiComponents.iconButton("Imprimir", IconFactory.PRINT, "#15803D", "btn-success");
        btnEditar = UiComponents.iconButton("Estado / Pago", IconFactory.EDIT, "#1E293B", "btn-secondary");
        btnEliminar = UiComponents.iconButton("Desactivar", IconFactory.TRASH, "#DC2626", "btn-danger");
        btnRestaurar = UiComponents.iconButton("Restaurar", IconFactory.RESTORE, "#15803D", "btn-success");
        btnRefrescar = UiComponents.iconButton("Actualizar", IconFactory.REFRESH, "#1E293B", "btn-secondary");

        HBox header = UiComponents.pageHeader(
                "Facturación",
                "Emisión de facturas de servicios y productos con recálculo automático y control de caja",
                btnNuevo, btnCierreCaja, btnRefrescar
        );

        // Banner de estado obligatorio de caja (abierta / sin apertura)
        lblPillCaja.getStyleClass().add("pill-inactive");
        lblMensajeCaja.setWrapText(true);
        lblMensajeCaja.setStyle("-fx-text-fill: #991B1B; -fx-font-size: 13px; -fx-font-weight: 600;");
        Region bannerSpacer = new Region();
        HBox.setHgrow(bannerSpacer, Priority.ALWAYS);
        bannerCaja.getChildren().addAll(lblPillCaja, lblMensajeCaja, bannerSpacer, btnAbrirCajaDirecto);
        bannerCaja.setAlignment(Pos.CENTER_LEFT);
        bannerCaja.setPadding(new Insets(12, 16, 12, 16));
        bannerCaja.setStyle("-fx-background-color: #FEF2F2; -fx-border-color: #FECACA; -fx-border-radius: 10; -fx-background-radius: 10;");

        txtBuscar.setPromptText("Buscar por ID, tipo de servicio, cliente, método de pago o estado...");
        txtBuscar.setPrefWidth(360);
        Region spacer = new Region();
        HBox.setHgrow(spacer, Priority.ALWAYS);
        HBox toolbar = new HBox(8, txtBuscar, chkInactivos, spacer, btnDetalles, btnImprimir, btnEditar, btnEliminar, btnRestaurar);
        toolbar.setAlignment(Pos.CENTER_LEFT);

        tabla.setColumnResizePolicy(TableView.CONSTRAINED_RESIZE_POLICY_FLEX_LAST_COLUMN);

        // 1. Primera columna: ID de la factura (orden ascendente 1, 2, 3, 4...)
        TableColumn<Factura, Number> colId = new TableColumn<>("ID");
        colId.setCellValueFactory(d -> new SimpleIntegerProperty(d.getValue().getIdFactura()));
        colId.setMinWidth(55);
        colId.setMaxWidth(70);

        // 2. Segunda columna: Tipo de servicio
        TableColumn<Factura, String> colTipoServicio = new TableColumn<>("Tipo de servicio");
        colTipoServicio.setCellValueFactory(d -> new SimpleStringProperty(
                d.getValue().getTipoServicio() != null && !d.getValue().getTipoServicio().isBlank()
                ? d.getValue().getTipoServicio()
                : "Sin ítems"));
        colTipoServicio.setMinWidth(160);
        colTipoServicio.setPrefWidth(205);

        TableColumn<Factura, String> colFecha = new TableColumn<>("Fecha Emisión");
        colFecha.setCellValueFactory(d -> new SimpleStringProperty(
                d.getValue().getFechaEmision() != null ? FMT.format(d.getValue().getFechaEmision()) : ""));
        colFecha.setMinWidth(128);
        colFecha.setMaxWidth(145);

        TableColumn<Factura, String> colCli = new TableColumn<>("Cliente");
        colCli.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombreCliente()));
        colCli.setMinWidth(145);

        TableColumn<Factura, String> colPago = new TableColumn<>("Método Pago");
        colPago.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getMetodoPago()));
        colPago.setMinWidth(125);
        colPago.setPrefWidth(150);

        TableColumn<Factura, String> colSub = new TableColumn<>("Subtotal");
        colSub.setCellValueFactory(d -> new SimpleStringProperty("L. " + d.getValue().getSubtotal()));
        colSub.setMinWidth(100);
        colSub.setMaxWidth(125);

        TableColumn<Factura, String> colTotal = new TableColumn<>("Total");
        colTotal.setCellValueFactory(d -> new SimpleStringProperty("L. " + d.getValue().getTotal()));
        colTotal.setMinWidth(105);
        colTotal.setMaxWidth(130);

        TableColumn<Factura, Boolean> colAct = new TableColumn<>("Registro");
        colAct.setCellValueFactory(d -> new SimpleBooleanProperty(d.getValue().isActivo()));
        colAct.setCellFactory(UiComponents.statusBadgeCellFactory());
        colAct.setMinWidth(90);
        colAct.setMaxWidth(105);

        // Última columna: Estado (Pagada / Pendiente / Anulada)
        TableColumn<Factura, String> colEstado = new TableColumn<>("Estado");
        colEstado.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getEstadoFactura()));
        colEstado.setMinWidth(120);
        colEstado.setPrefWidth(126);
        colEstado.setMaxWidth(145);
        colEstado.setCellFactory(col -> new TableCell<>() {
            @Override
            protected void updateItem(String estado, boolean empty) {
                super.updateItem(estado, empty);
                if (empty || estado == null) {
                    setGraphic(null);
                    setText(null);
                } else {
                    Label pill = new Label(estado);
                    String lower = estado.toLowerCase();
                    if (lower.contains("pagad")) {
                        pill.getStyleClass().add("pill-active");
                    } else if (lower.contains("anulad") || lower.contains("cancel")) {
                        pill.getStyleClass().add("pill-inactive");
                    } else {
                        pill.getStyleClass().add("pill-warning");
                    }
                    setGraphic(pill);
                    setText(null);
                }
            }
        });

        tabla.getColumns().addAll(
                colId, colTipoServicio, colFecha, colCli, colPago, colSub, colTotal, colAct, colEstado
        );

        VBox card = new VBox(14, toolbar, tabla);
        card.getStyleClass().add("card");
        VBox.setVgrow(card, Priority.ALWAYS);
        VBox.setVgrow(tabla, Priority.ALWAYS);
        getChildren().addAll(header, bannerCaja, card);
    }

    public void actualizarBannerCajaAbierta(int idCierre, String responsable, String resumenMontos) {
        lblPillCaja.setText("CAJA ABIERTA #" + idCierre);
        lblPillCaja.getStyleClass().setAll("pill-active");
        lblMensajeCaja.setText("Responsable: " + responsable + " · " + resumenMontos);
        lblMensajeCaja.setStyle("-fx-text-fill: #0D3538; -fx-font-size: 13px; -fx-font-weight: 600;");
        bannerCaja.setStyle("-fx-background-color: #F0FDFA; -fx-border-color: #99F6E4; -fx-border-radius: 10; -fx-background-radius: 10;");
        btnAbrirCajaDirecto.setVisible(false);
        btnAbrirCajaDirecto.setManaged(false);
    }

    public void actualizarBannerCajaCerrada() {
        lblPillCaja.setText("CAJA CERRADA");
        lblPillCaja.getStyleClass().setAll("pill-inactive");
        lblMensajeCaja.setText("No puedes realizar operaciones de facturación sin haber realizado la apertura de caja");
        lblMensajeCaja.setStyle("-fx-text-fill: #991B1B; -fx-font-size: 13px; -fx-font-weight: 600;");
        bannerCaja.setStyle("-fx-background-color: #FEF2F2; -fx-border-color: #FECACA; -fx-border-radius: 10; -fx-background-radius: 10;");
        btnAbrirCajaDirecto.setVisible(true);
        btnAbrirCajaDirecto.setManaged(true);
    }

    public TextField getTxtBuscar() {
        return txtBuscar;
    }

    public CheckBox getChkInactivos() {
        return chkInactivos;
    }

    public Button getBtnNuevo() {
        return btnNuevo;
    }

    public Button getBtnCierreCaja() {
        return btnCierreCaja;
    }

    public Button getBtnAbrirCajaDirecto() {
        return btnAbrirCajaDirecto;
    }

    public Button getBtnDetalles() {
        return btnDetalles;
    }

    public Button getBtnImprimir() {
        return btnImprimir;
    }

    public Button getBtnEditar() {
        return btnEditar;
    }

    public Button getBtnEliminar() {
        return btnEliminar;
    }

    public Button getBtnRestaurar() {
        return btnRestaurar;
    }

    public Button getBtnRefrescar() {
        return btnRefrescar;
    }

    public Label getLblMensajeCaja() {
        return lblMensajeCaja;
    }

    public TableView<Factura> getTabla() {
        return tabla;
    }
}
