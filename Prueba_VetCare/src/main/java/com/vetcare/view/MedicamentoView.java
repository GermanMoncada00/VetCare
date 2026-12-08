package com.vetcare.view;

import com.vetcare.model.Medicamento;
import com.vetcare.util.IconFactory;
import com.vetcare.util.ProductImageManager;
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

public class MedicamentoView extends VBox {

    private final TextField txtBuscar = new TextField();
    private final CheckBox chkInactivos = new CheckBox("Mostrar inactivos");
    private final Button btnNuevo;
    private final Button btnEditar;
    private final Button btnEliminar;
    private final Button btnRestaurar;
    private final Button btnRefrescar;
    private final TableView<Medicamento> tabla = new TableView<>();

    public MedicamentoView() {
        setSpacing(16);
        setPadding(new Insets(24, 28, 24, 28));
        getStyleClass().add("content-area");

        btnNuevo = UiComponents.iconButton("Nuevo", IconFactory.PLUS, "#FFFFFF", "btn-primary");
        btnEditar = UiComponents.iconButton("Editar", IconFactory.EDIT, "#FFFFFF", "btn-info");
        btnEliminar = UiComponents.iconButton("Desactivar", IconFactory.TRASH, "#DC2626", "btn-danger");
        btnRestaurar = UiComponents.iconButton("Restaurar", IconFactory.RESTORE, "#15803D", "btn-success");
        btnRefrescar = UiComponents.iconButton("Actualizar", IconFactory.REFRESH, "#1E293B", "btn-secondary");

        HBox header = UiComponents.pageHeader("Medicamentos", "Catálogo farmacológico con control de vencimiento", btnNuevo, btnRefrescar);

        txtBuscar.setPromptText("Buscar medicamento...");
        txtBuscar.setPrefWidth(260);
        Region spacer = new Region();
        HBox.setHgrow(spacer, Priority.ALWAYS);
        HBox toolbar = new HBox(10, txtBuscar, chkInactivos, spacer, btnEditar, btnEliminar, btnRestaurar);
        toolbar.setAlignment(Pos.CENTER_LEFT);

        tabla.getStyleClass().add("product-table");
        tabla.setColumnResizePolicy(TableView.CONSTRAINED_RESIZE_POLICY_FLEX_LAST_COLUMN);

        TableColumn<Medicamento, Number> colId = new TableColumn<>("ID");
        colId.setCellValueFactory(d -> new SimpleIntegerProperty(d.getValue().getIdMedicamento()));
        colId.setMaxWidth(60);

        TableColumn<Medicamento, String> colImg = new TableColumn<>("Imagen");
        colImg.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getRutaImagen()));
        colImg.setSortable(false);
        colImg.setMinWidth(68);
        colImg.setMaxWidth(74);
        colImg.setCellFactory(UiComponents.thumbnailCellFactory(ProductImageManager.MEDICAMENTOS_IMAGES_DIR));

        TableColumn<Medicamento, String> colNombre = new TableColumn<>("Medicamento");
        colNombre.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombreMedicamento()));

        TableColumn<Medicamento, String> colPres = new TableColumn<>("Presentación");
        colPres.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getPresentacion() != null ? d.getValue().getPresentacion() : ""));

        TableColumn<Medicamento, String> colFab = new TableColumn<>("Fabricación");
        colFab.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getFechaFabricacion() != null ? d.getValue().getFechaFabricacion().toString() : ""));

        TableColumn<Medicamento, String> colVen = new TableColumn<>("Vencimiento");
        colVen.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getFechaVencimiento() != null ? d.getValue().getFechaVencimiento().toString() : ""));

        TableColumn<Medicamento, Boolean> colEst = new TableColumn<>("Estado");
        colEst.setCellValueFactory(d -> new SimpleBooleanProperty(d.getValue().isActivo()));
        colEst.setCellFactory(UiComponents.statusBadgeCellFactory());
        colEst.setMaxWidth(110);

        tabla.getColumns().addAll(colId, colImg, colNombre, colPres, colFab, colVen, colEst);

        VBox card = new VBox(14, toolbar, tabla);
        card.getStyleClass().add("card");
        VBox.setVgrow(card, Priority.ALWAYS);
        VBox.setVgrow(tabla, Priority.ALWAYS);
        getChildren().addAll(header, card);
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

    public TableView<Medicamento> getTabla() {
        return tabla;
    }
}
