package com.vetcare.view;

import com.vetcare.model.Cita;
import com.vetcare.util.IconFactory;
import javafx.beans.property.SimpleBooleanProperty;
import javafx.beans.property.SimpleIntegerProperty;
import javafx.beans.property.SimpleStringProperty;
import javafx.geometry.Insets;
import javafx.geometry.Pos;
import javafx.scene.control.Button;
import javafx.scene.control.CheckBox;
import javafx.scene.control.Label;
import javafx.scene.control.TableColumn;
import javafx.scene.control.TableView;
import javafx.scene.control.TextField;
import javafx.scene.layout.HBox;
import javafx.scene.layout.Priority;
import javafx.scene.layout.Region;
import javafx.scene.layout.VBox;

public class CitaView extends VBox {

    private final Label lblTitulo = new Label("Agenda de Citas");
    private final Label lblSubtitulo = new Label("Programación de citas con validación automática de disponibilidad");
    private final TextField txtBuscar = new TextField();
    private final CheckBox chkSoloPendientes = new CheckBox("Solo pendientes");
    private final CheckBox chkInactivos = new CheckBox("Mostrar inactivas");
    private final Button btnNuevo;
    private final Button btnEditar;
    private final Button btnEliminar;
    private final Button btnRestaurar;
    private final Button btnRefrescar;
    private final TableView<Cita> tabla = new TableView<>();

    public CitaView() {
        setSpacing(16);
        setPadding(new Insets(24, 28, 24, 28));
        getStyleClass().add("content-area");

        btnNuevo = UiComponents.iconButton("Agendar Cita", IconFactory.PLUS, "#FFFFFF", "btn-primary");
        btnEditar = UiComponents.iconButton("Editar / Estado", IconFactory.EDIT, "#FFFFFF", "btn-info");
        btnEliminar = UiComponents.iconButton("Desactivar", IconFactory.TRASH, "#DC2626", "btn-danger");
        btnRestaurar = UiComponents.iconButton("Restaurar", IconFactory.RESTORE, "#15803D", "btn-success");
        btnRefrescar = UiComponents.iconButton("Actualizar", IconFactory.REFRESH, "#1E293B", "btn-secondary");

        lblTitulo.getStyleClass().add("page-title");
        lblSubtitulo.getStyleClass().add("page-subtitle");
        VBox titleBox = new VBox(2, lblTitulo, lblSubtitulo);
        Region headerSpacer = new Region();
        HBox.setHgrow(headerSpacer, Priority.ALWAYS);
        HBox header = new HBox(12, titleBox, headerSpacer, btnNuevo, btnRefrescar);
        header.setAlignment(Pos.CENTER_LEFT);

        txtBuscar.setPromptText("Filtrar por paciente, propietario, veterinario o estado...");
        txtBuscar.setPrefWidth(310);
        Region spacer = new Region();
        HBox.setHgrow(spacer, Priority.ALWAYS);
        HBox toolbar = new HBox(10, txtBuscar, chkSoloPendientes, chkInactivos, spacer, btnEditar, btnEliminar, btnRestaurar);
        toolbar.setAlignment(Pos.CENTER_LEFT);

        tabla.setColumnResizePolicy(TableView.CONSTRAINED_RESIZE_POLICY_FLEX_LAST_COLUMN);

        TableColumn<Cita, Number> colId = new TableColumn<>("#");
        colId.setCellValueFactory(d -> new SimpleIntegerProperty(d.getValue().getIdCita()));
        colId.setMaxWidth(60);

        TableColumn<Cita, String> colFecha = new TableColumn<>("Fecha");
        colFecha.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getFechaCita() != null ? d.getValue().getFechaCita().toString() : ""));
        colFecha.setMaxWidth(110);

        TableColumn<Cita, String> colHora = new TableColumn<>("Hora");
        colHora.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getHoraCita() != null ? d.getValue().getHoraCita().toString() : ""));
        colHora.setMaxWidth(85);

        TableColumn<Cita, String> colPac = new TableColumn<>("Paciente");
        colPac.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getCodigoPaciente() + " · " + d.getValue().getNombrePaciente()));

        TableColumn<Cita, String> colCli = new TableColumn<>("Propietario");
        colCli.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombreCliente()));

        TableColumn<Cita, String> colVet = new TableColumn<>("Veterinario");
        colVet.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombreVeterinario()));

        TableColumn<Cita, String> colMot = new TableColumn<>("Motivo");
        colMot.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getMotivo()));

        TableColumn<Cita, String> colEstCita = new TableColumn<>("Estado Cita");
        colEstCita.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getEstadoCita()));
        colEstCita.setMaxWidth(120);

        TableColumn<Cita, Boolean> colAct = new TableColumn<>("Registro");
        colAct.setCellValueFactory(d -> new SimpleBooleanProperty(d.getValue().isActivo()));
        colAct.setCellFactory(UiComponents.statusBadgeCellFactory());
        colAct.setMaxWidth(95);

        tabla.getColumns().addAll(colId, colFecha, colHora, colPac, colCli, colVet, colMot, colEstCita, colAct);

        VBox card = new VBox(14, toolbar, tabla);
        card.getStyleClass().add("card");
        VBox.setVgrow(card, Priority.ALWAYS);
        VBox.setVgrow(tabla, Priority.ALWAYS);

        getChildren().addAll(header, card);
    }

    public Label getLblTitulo() {
        return lblTitulo;
    }

    public Label getLblSubtitulo() {
        return lblSubtitulo;
    }

    public TextField getTxtBuscar() {
        return txtBuscar;
    }

    public CheckBox getChkSoloPendientes() {
        return chkSoloPendientes;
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

    public TableView<Cita> getTabla() {
        return tabla;
    }
}
