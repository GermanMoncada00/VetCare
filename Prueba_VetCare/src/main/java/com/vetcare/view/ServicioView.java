package com.vetcare.view;

import com.vetcare.model.Servicio;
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

public class ServicioView extends VBox {

    private final TextField txtBuscar = new TextField();
    private final CheckBox chkInactivos = new CheckBox("Mostrar inactivos");
    private final Button btnNuevo;
    private final Button btnEditar;
    private final Button btnEliminar;
    private final Button btnRestaurar;
    private final Button btnRefrescar;
    private final TableView<Servicio> tabla = new TableView<>();

    public ServicioView() {
        setSpacing(16);
        setPadding(new Insets(24, 28, 24, 28));
        getStyleClass().add("content-area");

        btnNuevo = UiComponents.iconButton("Nuevo Servicio", IconFactory.PLUS, "#FFFFFF", "btn-primary");
        btnEditar = UiComponents.iconButton("Editar", IconFactory.EDIT, "#FFFFFF", "btn-info");
        btnEliminar = UiComponents.iconButton("Desactivar", IconFactory.TRASH, "#DC2626", "btn-danger");
        btnRestaurar = UiComponents.iconButton("Restaurar", IconFactory.RESTORE, "#15803D", "btn-success");
        btnRefrescar = UiComponents.iconButton("Actualizar", IconFactory.REFRESH, "#1E293B", "btn-secondary");

        HBox header = UiComponents.pageHeader("Servicios Veterinarios", "Catálogo de consultas, cirugías, grooming y procedimientos", btnNuevo, btnRefrescar);

        txtBuscar.setPromptText("Buscar servicio...");
        txtBuscar.setPrefWidth(280);
        Region spacer = new Region();
        HBox.setHgrow(spacer, Priority.ALWAYS);
        HBox toolbar = new HBox(10, txtBuscar, chkInactivos, spacer, btnEditar, btnEliminar, btnRestaurar);
        toolbar.setAlignment(Pos.CENTER_LEFT);

        tabla.setColumnResizePolicy(TableView.CONSTRAINED_RESIZE_POLICY_FLEX_LAST_COLUMN);

        TableColumn<Servicio, Number> colId = new TableColumn<>("ID");
        colId.setCellValueFactory(d -> new SimpleIntegerProperty(d.getValue().getIdServicio()));
        colId.setMaxWidth(70);

        TableColumn<Servicio, String> colNom = new TableColumn<>("Servicio");
        colNom.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombreServicio()));

        TableColumn<Servicio, String> colDesc = new TableColumn<>("Descripción");
        colDesc.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getDescripcion() != null ? d.getValue().getDescripcion() : ""));

        TableColumn<Servicio, String> colPrecio = new TableColumn<>("Precio (L.)");
        colPrecio.setCellValueFactory(d -> new SimpleStringProperty("L. " + d.getValue().getPrecio()));
        colPrecio.setMaxWidth(130);

        TableColumn<Servicio, Boolean> colEst = new TableColumn<>("Estado");
        colEst.setCellValueFactory(d -> new SimpleBooleanProperty(d.getValue().isEstado()));
        colEst.setCellFactory(UiComponents.statusBadgeCellFactory());
        colEst.setMaxWidth(110);

        tabla.getColumns().addAll(colId, colNom, colDesc, colPrecio, colEst);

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

    public TableView<Servicio> getTabla() {
        return tabla;
    }
}
