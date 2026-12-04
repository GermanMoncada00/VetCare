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
    private final Button btnDetalles;
    private final Button btnEditar;
    private final Button btnEliminar;
    private final Button btnRestaurar;
    private final Button btnRefrescar;
    private final TableView<Factura> tabla = new TableView<>();

    public FacturaView() {
        setSpacing(16);
        setPadding(new Insets(24, 28, 24, 28));
        getStyleClass().add("content-area");

        btnNuevo = UiComponents.iconButton("Nueva Factura", IconFactory.PLUS, "#FFFFFF", "btn-primary");
        btnDetalles = UiComponents.iconButton("Detalles / Ítems", IconFactory.INVOICE, "#FFFFFF", "btn-info");
        btnEditar = UiComponents.iconButton("Estado / Pago", IconFactory.EDIT, "#1E293B", "btn-secondary");
        btnEliminar = UiComponents.iconButton("Desactivar", IconFactory.TRASH, "#DC2626", "btn-danger");
        btnRestaurar = UiComponents.iconButton("Restaurar", IconFactory.RESTORE, "#15803D", "btn-success");
        btnRefrescar = UiComponents.iconButton("Actualizar", IconFactory.REFRESH, "#1E293B", "btn-secondary");

        HBox header = UiComponents.pageHeader("Facturación", "Emisión de facturas de servicios y productos con recálculo automático", btnNuevo, btnRefrescar);

        txtBuscar.setPromptText("Buscar por cliente, método de pago o estado...");
        txtBuscar.setPrefWidth(300);
        Region spacer = new Region();
        HBox.setHgrow(spacer, Priority.ALWAYS);
        HBox toolbar = new HBox(8, txtBuscar, chkInactivos, spacer, btnDetalles, btnEditar, btnEliminar, btnRestaurar);
        toolbar.setAlignment(Pos.CENTER_LEFT);

        tabla.setColumnResizePolicy(TableView.CONSTRAINED_RESIZE_POLICY_FLEX_LAST_COLUMN);

        TableColumn<Factura, Number> colId = new TableColumn<>("No.");
        colId.setCellValueFactory(d -> new SimpleIntegerProperty(d.getValue().getIdFactura()));
        colId.setMaxWidth(65);

        TableColumn<Factura, String> colFecha = new TableColumn<>("Fecha Emisión");
        colFecha.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getFechaEmision() != null ? FMT.format(d.getValue().getFechaEmision()) : ""));
        colFecha.setMaxWidth(135);

        TableColumn<Factura, String> colCli = new TableColumn<>("Cliente");
        colCli.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombreCliente()));

        TableColumn<Factura, String> colPago = new TableColumn<>("Método Pago");
        colPago.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getMetodoPago()));

        TableColumn<Factura, String> colEstFac = new TableColumn<>("Estado Factura");
        colEstFac.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getEstadoFactura()));

        TableColumn<Factura, String> colSub = new TableColumn<>("Subtotal");
        colSub.setCellValueFactory(d -> new SimpleStringProperty("L. " + d.getValue().getSubtotal()));
        colSub.setMaxWidth(110);

        TableColumn<Factura, String> colTotal = new TableColumn<>("Total");
        colTotal.setCellValueFactory(d -> new SimpleStringProperty("L. " + d.getValue().getTotal()));
        colTotal.setMaxWidth(120);

        TableColumn<Factura, Boolean> colAct = new TableColumn<>("Registro");
        colAct.setCellValueFactory(d -> new SimpleBooleanProperty(d.getValue().isActivo()));
        colAct.setCellFactory(UiComponents.statusBadgeCellFactory());
        colAct.setMaxWidth(95);

        tabla.getColumns().addAll(colId, colFecha, colCli, colPago, colEstFac, colSub, colTotal, colAct);

        VBox card = new VBox(14, toolbar, tabla);
        card.getStyleClass().add("card");
        VBox.setVgrow(card, Priority.ALWAYS);
        VBox.setVgrow(tabla, Priority.ALWAYS);
        getChildren().addAll(header, card);
    }

    public TextField getTxtBuscar() { return txtBuscar; }
    public CheckBox getChkInactivos() { return chkInactivos; }
    public Button getBtnNuevo() { return btnNuevo; }
    public Button getBtnDetalles() { return btnDetalles; }
    public Button getBtnEditar() { return btnEditar; }
    public Button getBtnEliminar() { return btnEliminar; }
    public Button getBtnRestaurar() { return btnRestaurar; }
    public Button getBtnRefrescar() { return btnRefrescar; }
    public TableView<Factura> getTabla() { return tabla; }
}
