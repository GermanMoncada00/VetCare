package com.vetcare.view;

import com.vetcare.model.Paciente;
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

public class PacienteView extends VBox {

    private final TextField txtBuscar = new TextField();
    private final CheckBox chkInactivos = new CheckBox("Mostrar inactivos");
    private final Button btnNuevo;
    private final Button btnEditar;
    private final Button btnEliminar;
    private final Button btnRestaurar;
    private final Button btnRefrescar;
    private final TableView<Paciente> tabla = new TableView<>();

    public PacienteView() {
        setSpacing(16);
        setPadding(new Insets(24, 28, 24, 28));
        getStyleClass().add("content-area");

        btnNuevo = UiComponents.iconButton("Nuevo Paciente", IconFactory.PLUS, "#FFFFFF", "btn-primary");
        btnEditar = UiComponents.iconButton("Editar", IconFactory.EDIT, "#FFFFFF", "btn-info");
        btnEliminar = UiComponents.iconButton("Desactivar", IconFactory.TRASH, "#DC2626", "btn-danger");
        btnRestaurar = UiComponents.iconButton("Restaurar", IconFactory.RESTORE, "#15803D", "btn-success");
        btnRefrescar = UiComponents.iconButton("Actualizar", IconFactory.REFRESH, "#1E293B", "btn-secondary");

        HBox header = UiComponents.pageHeader("Pacientes (Mascotas)", "Registro clínico de mascotas y sus propietarios", btnNuevo, btnRefrescar);

        txtBuscar.setPromptText("Buscar por código, nombre, dueño, especie o raza...");
        txtBuscar.setPrefWidth(340);
        Region spacer = new Region();
        HBox.setHgrow(spacer, Priority.ALWAYS);
        HBox toolbar = new HBox(10, txtBuscar, chkInactivos, spacer, btnEditar, btnEliminar, btnRestaurar);
        toolbar.setAlignment(Pos.CENTER_LEFT);

        tabla.setColumnResizePolicy(TableView.CONSTRAINED_RESIZE_POLICY_FLEX_LAST_COLUMN);

        TableColumn<Paciente, String> colCod = new TableColumn<>("Código");
        colCod.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getCodigoPaciente()));
        colCod.setMaxWidth(95);

        TableColumn<Paciente, String> colNom = new TableColumn<>("Nombre");
        colNom.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombre()));

        TableColumn<Paciente, String> colDue = new TableColumn<>("Propietario");
        colDue.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombreCliente()));

        TableColumn<Paciente, String> colEsp = new TableColumn<>("Especie / Raza");
        colEsp.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombreEspecie() + " · " + d.getValue().getNombreRaza()));

        TableColumn<Paciente, String> colSex = new TableColumn<>("Sexo");
        colSex.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombreSexo()));
        colSex.setMaxWidth(90);

        TableColumn<Paciente, String> colPeso = new TableColumn<>("Peso (kg)");
        colPeso.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getPesoKg() != null ? d.getValue().getPesoKg().toPlainString() : "-"));
        colPeso.setMaxWidth(90);

        TableColumn<Paciente, String> colEstPac = new TableColumn<>("Condición");
        colEstPac.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombreEstadoPaciente()));

        TableColumn<Paciente, Boolean> colAct = new TableColumn<>("Estado");
        colAct.setCellValueFactory(d -> new SimpleBooleanProperty(d.getValue().isActivo()));
        colAct.setCellFactory(UiComponents.statusBadgeCellFactory());
        colAct.setMaxWidth(100);

        tabla.getColumns().addAll(colCod, colNom, colDue, colEsp, colSex, colPeso, colEstPac, colAct);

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

    public TableView<Paciente> getTabla() {
        return tabla;
    }
}
