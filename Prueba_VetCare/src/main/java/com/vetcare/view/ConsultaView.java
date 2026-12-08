package com.vetcare.view;

import com.vetcare.model.Consulta;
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

public class ConsultaView extends VBox {

    private static final DateTimeFormatter FMT = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm");

    private final TextField txtBuscar = new TextField();
    private final CheckBox chkInactivos = new CheckBox("Mostrar inactivas");
    private final Button btnNuevo;
    private final Button btnEditar;
    private final Button btnExpediente;
    private final Button btnEliminar;
    private final Button btnRestaurar;
    private final Button btnRefrescar;
    private final TableView<Consulta> tabla = new TableView<>();

    public ConsultaView() {
        setSpacing(16);
        setPadding(new Insets(24, 28, 24, 28));
        getStyleClass().add("content-area");

        btnNuevo = UiComponents.iconButton("Nueva Consulta", IconFactory.PLUS, "#FFFFFF", "btn-primary");
        btnExpediente = UiComponents.iconButton("Diagnósticos / Rx / Vacunas", IconFactory.MEDICAL, "#FFFFFF", "btn-info");
        btnEditar = UiComponents.iconButton("Editar", IconFactory.EDIT, "#1E293B", "btn-secondary");
        btnEliminar = UiComponents.iconButton("Desactivar", IconFactory.TRASH, "#DC2626", "btn-danger");
        btnRestaurar = UiComponents.iconButton("Restaurar", IconFactory.RESTORE, "#15803D", "btn-success");
        btnRefrescar = UiComponents.iconButton("Actualizar", IconFactory.REFRESH, "#1E293B", "btn-secondary");

        HBox header = UiComponents.pageHeader("Consultas Clínicas", "Atención médica, diagnósticos, prescripciones y vacunaciones", btnNuevo, btnRefrescar);

        txtBuscar.setPromptText("Buscar por paciente, dueño o síntomas...");
        txtBuscar.setPrefWidth(290);
        Region spacer = new Region();
        HBox.setHgrow(spacer, Priority.ALWAYS);
        HBox toolbar = new HBox(8, txtBuscar, chkInactivos, spacer, btnExpediente, btnEditar, btnEliminar, btnRestaurar);
        toolbar.setAlignment(Pos.CENTER_LEFT);

        tabla.setColumnResizePolicy(TableView.CONSTRAINED_RESIZE_POLICY_FLEX_LAST_COLUMN);

        TableColumn<Consulta, Number> colId = new TableColumn<>("#");
        colId.setCellValueFactory(d -> new SimpleIntegerProperty(d.getValue().getIdConsulta()));
        colId.setMaxWidth(60);

        TableColumn<Consulta, String> colFecha = new TableColumn<>("Fecha");
        colFecha.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getFechaConsulta() != null ? FMT.format(d.getValue().getFechaConsulta()) : ""));
        colFecha.setMaxWidth(135);

        TableColumn<Consulta, String> colPac = new TableColumn<>("Paciente");
        colPac.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getIdPaciente() + " · " + d.getValue().getNombrePaciente()));

        TableColumn<Consulta, String> colCli = new TableColumn<>("Propietario");
        colCli.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombreCliente()));

        TableColumn<Consulta, String> colSignos = new TableColumn<>("Peso / Temp");
        colSignos.setCellValueFactory(d -> new SimpleStringProperty(
                (d.getValue().getPesoActual() != null ? d.getValue().getPesoActual() + " kg" : "-")
                + " / " + (d.getValue().getTemperatura() != null ? d.getValue().getTemperatura() + " °C" : "-")
        ));
        colSignos.setMaxWidth(135);

        TableColumn<Consulta, String> colSin = new TableColumn<>("Síntomas");
        colSin.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getSintomas()));

        TableColumn<Consulta, Boolean> colAct = new TableColumn<>("Estado");
        colAct.setCellValueFactory(d -> new SimpleBooleanProperty(d.getValue().isActivo()));
        colAct.setCellFactory(UiComponents.statusBadgeCellFactory());
        colAct.setMaxWidth(95);

        tabla.getColumns().addAll(colId, colFecha, colPac, colCli, colSignos, colSin, colAct);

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

    public Button getBtnExpediente() {
        return btnExpediente;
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

    public TableView<Consulta> getTabla() {
        return tabla;
    }
}
