package com.vetcare.view;

import com.vetcare.model.Cliente;
import com.vetcare.util.IconFactory;
import javafx.beans.property.SimpleBooleanProperty;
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

public class ClienteView extends VBox {

    private final TextField txtBuscar = new TextField();
    private final CheckBox chkInactivos = new CheckBox("Mostrar inactivos");
    private final Button btnNuevo;
    private final Button btnEditar;
    private final Button btnEliminar;
    private final Button btnRestaurar;
    private final Button btnRefrescar;
    private final TableView<Cliente> tabla = new TableView<>();

    public ClienteView() {
        setSpacing(16);
        setPadding(new Insets(24, 28, 24, 28));
        getStyleClass().add("content-area");

        btnNuevo = UiComponents.iconButton("Nuevo Cliente", IconFactory.PLUS, "#FFFFFF", "btn-primary");
        btnEditar = UiComponents.iconButton("Editar", IconFactory.EDIT, "#FFFFFF", "btn-info");
        btnEliminar = UiComponents.iconButton("Desactivar", IconFactory.TRASH, "#DC2626", "btn-danger");
        btnRestaurar = UiComponents.iconButton("Restaurar", IconFactory.RESTORE, "#15803D", "btn-success");
        btnRefrescar = UiComponents.iconButton("Actualizar", IconFactory.REFRESH, "#1E293B", "btn-secondary");

        HBox header = UiComponents.pageHeader("Clientes / Propietarios", "Gestión de propietarios de mascotas registrados", btnNuevo, btnRefrescar);

        txtBuscar.setPromptText("Buscar por identidad, nombre o teléfono...");
        txtBuscar.setPrefWidth(300);
        Region spacer = new Region();
        HBox.setHgrow(spacer, Priority.ALWAYS);
        HBox toolbar = new HBox(10, txtBuscar, chkInactivos, spacer, btnEditar, btnEliminar, btnRestaurar);
        toolbar.setAlignment(Pos.CENTER_LEFT);

        tabla.setColumnResizePolicy(TableView.CONSTRAINED_RESIZE_POLICY_FLEX_LAST_COLUMN);

        TableColumn<Cliente, String> colDni = new TableColumn<>("Identidad");
        colDni.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNumIdentidad()));

        TableColumn<Cliente, String> colNom = new TableColumn<>("Nombre Completo");
        colNom.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombreCompleto()));

        TableColumn<Cliente, String> colTel = new TableColumn<>("Teléfono");
        colTel.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getTelefono()));

        TableColumn<Cliente, String> colCor = new TableColumn<>("Correo");
        colCor.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getCorreo() != null ? d.getValue().getCorreo() : ""));

        TableColumn<Cliente, String> colDir = new TableColumn<>("Dirección");
        colDir.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getDireccion() != null ? d.getValue().getDireccion() : ""));

        TableColumn<Cliente, Boolean> colEst = new TableColumn<>("Estado");
        colEst.setCellValueFactory(d -> new SimpleBooleanProperty(d.getValue().isActivo()));
        colEst.setCellFactory(UiComponents.statusBadgeCellFactory());
        colEst.setMaxWidth(110);

        tabla.getColumns().addAll(colDni, colNom, colTel, colCor, colDir, colEst);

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

    public TableView<Cliente> getTabla() {
        return tabla;
    }
}
