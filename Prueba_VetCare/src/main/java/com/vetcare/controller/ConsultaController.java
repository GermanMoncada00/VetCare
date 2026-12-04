package com.vetcare.controller;

import com.vetcare.dao.CatalogoDAO;
import com.vetcare.dao.CatalogoTipo;
import com.vetcare.dao.CitaDAO;
import com.vetcare.dao.ConsultaDAO;
import com.vetcare.dao.MedicamentoDAO;
import com.vetcare.dao.PacienteDAO;
import com.vetcare.dao.PersonalDAO;
import com.vetcare.model.CatalogoItem;
import com.vetcare.model.Cita;
import com.vetcare.model.Consulta;
import com.vetcare.model.Medicamento;
import com.vetcare.model.Paciente;
import com.vetcare.model.Veterinario;
import com.vetcare.util.AlertUtil;
import com.vetcare.view.ConsultaView;
import com.vetcare.view.UiComponents;
import javafx.beans.property.SimpleStringProperty;
import javafx.collections.FXCollections;
import javafx.collections.ObservableList;
import javafx.collections.transformation.FilteredList;
import javafx.geometry.Insets;
import javafx.scene.control.Button;
import javafx.scene.control.ButtonBar;
import javafx.scene.control.ButtonType;
import javafx.scene.control.ComboBox;
import javafx.scene.control.DatePicker;
import javafx.scene.control.Dialog;
import javafx.scene.control.Tab;
import javafx.scene.control.TabPane;
import javafx.scene.control.TableColumn;
import javafx.scene.control.TableView;
import javafx.scene.control.TextArea;
import javafx.scene.control.TextField;
import javafx.scene.layout.HBox;
import javafx.scene.layout.VBox;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

public class ConsultaController {

    private final ConsultaView view;
    private final ConsultaDAO dao = new ConsultaDAO();
    private final PacienteDAO pacienteDAO = new PacienteDAO();
    private final CitaDAO citaDAO = new CitaDAO();
    private final MedicamentoDAO medicamentoDAO = new MedicamentoDAO();
    private final CatalogoDAO catalogoDAO = new CatalogoDAO();
    private final PersonalDAO personalDAO = new PersonalDAO();
    private final ObservableList<Consulta> master = FXCollections.observableArrayList();
    private final FilteredList<Consulta> filtered;

    public ConsultaController(ConsultaView view) {
        this.view = view;
        this.filtered = new FilteredList<>(master, c -> true);
        view.getTabla().setItems(filtered);

        view.getBtnRefrescar().setOnAction(e -> cargar());
        view.getChkInactivos().setOnAction(e -> cargar());
        view.getTxtBuscar().textProperty().addListener((o, ov, nv) -> {
            String t = nv == null ? "" : nv.trim().toLowerCase();
            filtered.setPredicate(c -> t.isEmpty()
                    || c.getNombrePaciente().toLowerCase().contains(t)
                    || c.getNombreCliente().toLowerCase().contains(t)
                    || c.getSintomas().toLowerCase().contains(t));
        });

        view.getBtnNuevo().setOnAction(e -> abrirFormulario(null));
        view.getBtnEditar().setOnAction(e -> {
            Consulta sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) { AlertUtil.warning("Selección", "Selecciona una consulta."); return; }
            abrirFormulario(sel);
        });
        view.getBtnExpediente().setOnAction(e -> {
            Consulta sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) { AlertUtil.warning("Selección", "Selecciona una consulta para ver su expediente."); return; }
            abrirExpediente(sel);
        });
        view.getBtnEliminar().setOnAction(e -> {
            Consulta sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) return;
            if (AlertUtil.confirm("Eliminado Lógico", "¿Desactivar la consulta #" + sel.getIdConsulta() + "?")) {
                try { dao.eliminar(sel.getIdConsulta()); cargar(); } catch (Exception ex) { AlertUtil.sqlError("desactivar consulta", ex); }
            }
        });
        view.getBtnRestaurar().setOnAction(e -> {
            Consulta sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) return;
            try { dao.restaurar(sel.getIdConsulta()); cargar(); } catch (Exception ex) { AlertUtil.sqlError("restaurar consulta", ex); }
        });

        cargar();
    }

    public void cargar() {
        try {
            master.setAll(dao.listar(view.getChkInactivos().isSelected()));
        } catch (Exception ex) {
            AlertUtil.sqlError("cargar consultas", ex);
        }
    }

    private void abrirFormulario(Consulta existente) {
        boolean esNuevo = (existente == null);
        try {
            List<Paciente> pacientes = pacienteDAO.listar(false);
            List<Cita> citas = citaDAO.listar(false);
            if (pacientes.isEmpty()) {
                AlertUtil.warning("Sin pacientes", "Primero registra al menos un paciente.");
                return;
            }

            Dialog<Consulta> dialog = new Dialog<>();
            dialog.setTitle(esNuevo ? "Registrar Consulta Clínica" : "Editar Consulta #" + existente.getIdConsulta());
            ButtonType btnGuardar = new ButtonType("Guardar", ButtonBar.ButtonData.OK_DONE);
            dialog.getDialogPane().getButtonTypes().addAll(btnGuardar, ButtonType.CANCEL);

            ComboBox<Paciente> cmbPac = new ComboBox<>(FXCollections.observableArrayList(pacientes));
            cmbPac.setMaxWidth(Double.MAX_VALUE);
            cmbPac.setDisable(!esNuevo);
            if (esNuevo) cmbPac.getSelectionModel().selectFirst();
            else pacientes.stream().filter(p -> p.getCodigoPaciente().equals(existente.getIdPaciente())).findFirst().ifPresent(cmbPac::setValue);

            ComboBox<Cita> cmbCita = new ComboBox<>();
            cmbCita.getItems().add(null);
            cmbCita.getItems().addAll(citas);
            cmbCita.setPromptText("Opcional: vincular a cita");
            cmbCita.setMaxWidth(Double.MAX_VALUE);
            cmbCita.setDisable(!esNuevo);

            TextField txtPeso = new TextField(esNuevo || existente.getPesoActual() == null ? "" : existente.getPesoActual().toPlainString());
            TextField txtTemp = new TextField(esNuevo || existente.getTemperatura() == null ? "" : existente.getTemperatura().toPlainString());
            TextArea txtSin = new TextArea(esNuevo ? "" : existente.getSintomas());
            txtSin.setPrefRowCount(3);
            TextArea txtObs = new TextArea(esNuevo || existente.getObservaciones() == null ? "" : existente.getObservaciones());
            txtObs.setPrefRowCount(2);

            VBox content = new VBox(10,
                    UiComponents.labeledField("Paciente *", cmbPac),
                    UiComponents.labeledField("Cita asociada (opcional)", cmbCita),
                    new HBox(10, UiComponents.labeledField("Peso actual (kg)", txtPeso), UiComponents.labeledField("Temperatura (°C)", txtTemp)),
                    UiComponents.labeledField("Síntomas *", txtSin),
                    UiComponents.labeledField("Observaciones", txtObs)
            );
            content.setPadding(new Insets(14));
            content.setPrefWidth(480);
            dialog.getDialogPane().setContent(content);

            dialog.setResultConverter(btn -> {
                if (btn == btnGuardar) {
                    Consulta c = esNuevo ? new Consulta() : existente;
                    c.setIdPaciente(cmbPac.getValue().getCodigoPaciente());
                    if (esNuevo && cmbCita.getValue() != null) c.setIdCita(cmbCita.getValue().getIdCita());
                    c.setPesoActual(txtPeso.getText().trim().isEmpty() ? null : new BigDecimal(txtPeso.getText().trim()));
                    c.setTemperatura(txtTemp.getText().trim().isEmpty() ? null : new BigDecimal(txtTemp.getText().trim()));
                    c.setSintomas(txtSin.getText().trim());
                    c.setObservaciones(txtObs.getText().trim());
                    return c;
                }
                return null;
            });

            dialog.showAndWait().ifPresent(c -> {
                try {
                    if (esNuevo) dao.insertar(c);
                    else dao.actualizar(c);
                    cargar();
                } catch (Exception ex) {
                    AlertUtil.sqlError("guardar consulta", ex);
                }
            });
        } catch (Exception ex) {
            AlertUtil.sqlError("abrir formulario de consulta", ex);
        }
    }

    private void abrirExpediente(Consulta consulta) {
        Dialog<Void> dialog = new Dialog<>();
        dialog.setTitle("Expediente Clínico - Consulta #" + consulta.getIdConsulta() + " (" + consulta.getNombrePaciente() + ")");
        dialog.getDialogPane().getButtonTypes().add(ButtonType.CLOSE);

        TabPane tabs = new TabPane();
        tabs.setTabClosingPolicy(TabPane.TabClosingPolicy.UNAVAILABLE);

        // --- TAB 1: Diagnósticos ---
        TableView<String[]> tblDiag = new TableView<>();
        tblDiag.setColumnResizePolicy(TableView.CONSTRAINED_RESIZE_POLICY_FLEX_LAST_COLUMN);
        tblDiag.setPrefHeight(200);
        TableColumn<String[], String> cTipo = new TableColumn<>("Tipo");
        cTipo.setCellValueFactory(d -> new SimpleStringProperty(d.getValue()[1]));
        cTipo.setMaxWidth(150);
        TableColumn<String[], String> cDesc = new TableColumn<>("Descripción");
        cDesc.setCellValueFactory(d -> new SimpleStringProperty(d.getValue()[2]));
        tblDiag.getColumns().addAll(cTipo, cDesc);

        TextField txtTipoDiag = new TextField();
        txtTipoDiag.setPromptText("Ej. Presuntivo / Definitivo");
        TextField txtDescDiag = new TextField();
        txtDescDiag.setPromptText("Descripción del diagnóstico");
        Button btnAddDiag = new Button("Agregar Diagnóstico");
        btnAddDiag.getStyleClass().add("btn-primary");

        Runnable reloadDiag = () -> {
            try { tblDiag.setItems(FXCollections.observableArrayList(dao.listarDiagnosticos(consulta.getIdConsulta()))); }
            catch (Exception ex) { AlertUtil.sqlError("cargar diagnósticos", ex); }
        };
        btnAddDiag.setOnAction(e -> {
            try {
                dao.insertarDiagnostico(txtDescDiag.getText().trim(), txtTipoDiag.getText().trim(), consulta.getIdConsulta());
                txtDescDiag.clear();
                reloadDiag.run();
            } catch (Exception ex) { AlertUtil.sqlError("agregar diagnóstico", ex); }
        });
        reloadDiag.run();

        VBox boxDiag = new VBox(10,
                new HBox(8, UiComponents.labeledField("Tipo", txtTipoDiag), UiComponents.labeledField("Diagnóstico *", txtDescDiag)),
                btnAddDiag, tblDiag);
        boxDiag.setPadding(new Insets(12));

        // --- TAB 2: Tratamientos ---
        TableView<String[]> tblTrat = new TableView<>();
        tblTrat.setColumnResizePolicy(TableView.CONSTRAINED_RESIZE_POLICY_FLEX_LAST_COLUMN);
        tblTrat.setPrefHeight(200);
        TableColumn<String[], String> cMed = new TableColumn<>("Medicamento");
        cMed.setCellValueFactory(d -> new SimpleStringProperty(d.getValue()[1]));
        TableColumn<String[], String> cDosis = new TableColumn<>("Dosis");
        cDosis.setCellValueFactory(d -> new SimpleStringProperty(d.getValue()[2]));
        TableColumn<String[], String> cFrec = new TableColumn<>("Frecuencia");
        cFrec.setCellValueFactory(d -> new SimpleStringProperty(d.getValue()[3]));
        TableColumn<String[], String> cDur = new TableColumn<>("Duración");
        cDur.setCellValueFactory(d -> new SimpleStringProperty(d.getValue()[4]));
        tblTrat.getColumns().addAll(cMed, cDosis, cFrec, cDur);

        ComboBox<Medicamento> cmbMed = new ComboBox<>();
        cmbMed.setMaxWidth(Double.MAX_VALUE);
        try { cmbMed.setItems(FXCollections.observableArrayList(medicamentoDAO.listar(false))); cmbMed.getSelectionModel().selectFirst(); } catch (Exception ignored) {}
        TextField txtDosis = new TextField();
        txtDosis.setPromptText("Ej. 1 tableta");
        TextField txtFrec = new TextField();
        txtFrec.setPromptText("Ej. Cada 12 horas");
        TextField txtDias = new TextField("7");
        Button btnAddTrat = new Button("Prescribir Tratamiento");
        btnAddTrat.getStyleClass().add("btn-primary");

        Runnable reloadTrat = () -> {
            try { tblTrat.setItems(FXCollections.observableArrayList(dao.listarTratamientos(consulta.getIdConsulta()))); }
            catch (Exception ex) { AlertUtil.sqlError("cargar tratamientos", ex); }
        };
        btnAddTrat.setOnAction(e -> {
            if (cmbMed.getValue() == null) { AlertUtil.warning("Medicamento", "Registra primero un medicamento en Mantenimiento."); return; }
            try {
                dao.insertarTratamiento(txtDosis.getText().trim(), Integer.parseInt(txtDias.getText().trim()),
                        txtFrec.getText().trim(), cmbMed.getValue().getIdMedicamento(), consulta.getIdConsulta());
                txtDosis.clear();
                txtFrec.clear();
                reloadTrat.run();
            } catch (Exception ex) { AlertUtil.sqlError("agregar tratamiento", ex); }
        });
        reloadTrat.run();

        VBox boxTrat = new VBox(10,
                UiComponents.labeledField("Medicamento *", cmbMed),
                new HBox(8, UiComponents.labeledField("Dosis *", txtDosis), UiComponents.labeledField("Frecuencia *", txtFrec), UiComponents.labeledField("Días *", txtDias)),
                btnAddTrat, tblTrat);
        boxTrat.setPadding(new Insets(12));

        // --- TAB 3: Vacunaciones ---
        TableView<String[]> tblVac = new TableView<>();
        tblVac.setColumnResizePolicy(TableView.CONSTRAINED_RESIZE_POLICY_FLEX_LAST_COLUMN);
        tblVac.setPrefHeight(200);
        TableColumn<String[], String> cVac = new TableColumn<>("Vacuna");
        cVac.setCellValueFactory(d -> new SimpleStringProperty(d.getValue()[1]));
        TableColumn<String[], String> cFApl = new TableColumn<>("Aplicación");
        cFApl.setCellValueFactory(d -> new SimpleStringProperty(d.getValue()[2]));
        TableColumn<String[], String> cFProx = new TableColumn<>("Próxima Dosis");
        cFProx.setCellValueFactory(d -> new SimpleStringProperty(d.getValue()[3]));
        TableColumn<String[], String> cLote = new TableColumn<>("Lote");
        cLote.setCellValueFactory(d -> new SimpleStringProperty(d.getValue()[4]));
        tblVac.getColumns().addAll(cVac, cFApl, cFProx, cLote);

        ComboBox<CatalogoItem> cmbVac = new ComboBox<>();
        cmbVac.setMaxWidth(Double.MAX_VALUE);
        ComboBox<Veterinario> cmbVet = new ComboBox<>();
        cmbVet.setMaxWidth(Double.MAX_VALUE);
        try {
            cmbVac.setItems(FXCollections.observableArrayList(catalogoDAO.listar(CatalogoTipo.VACUNA, false)));
            cmbVac.getSelectionModel().selectFirst();
            cmbVet.setItems(FXCollections.observableArrayList(personalDAO.listarVeterinarios(false)));
            cmbVet.getSelectionModel().selectFirst();
        } catch (Exception ignored) {}
        DatePicker dpApl = new DatePicker(LocalDate.now());
        DatePicker dpProx = new DatePicker(LocalDate.now().plusYears(1));
        TextField txtLote = new TextField();
        txtLote.setPromptText("Lote opcional");
        Button btnAddVac = new Button("Registrar Vacuna");
        btnAddVac.getStyleClass().add("btn-primary");

        Runnable reloadVac = () -> {
            try { tblVac.setItems(FXCollections.observableArrayList(dao.listarVacunacionesPaciente(consulta.getIdPaciente()))); }
            catch (Exception ex) { AlertUtil.sqlError("cargar vacunaciones", ex); }
        };
        btnAddVac.setOnAction(e -> {
            if (cmbVac.getValue() == null || cmbVet.getValue() == null) {
                AlertUtil.warning("Datos faltantes", "Verifica que existan vacunas y veterinarios activos.");
                return;
            }
            try {
                dao.insertarVacunacion(dpApl.getValue(), dpProx.getValue(), txtLote.getText().trim(),
                        consulta.getIdPaciente(), cmbVac.getValue().getId(), cmbVet.getValue().getIdVeterinario(), consulta.getIdConsulta());
                txtLote.clear();
                reloadVac.run();
            } catch (Exception ex) { AlertUtil.sqlError("registrar vacunación", ex); }
        });
        reloadVac.run();

        VBox boxVac = new VBox(10,
                new HBox(8, UiComponents.labeledField("Vacuna *", cmbVac), UiComponents.labeledField("Veterinario *", cmbVet)),
                new HBox(8, UiComponents.labeledField("Fecha *", dpApl), UiComponents.labeledField("Próxima Dosis", dpProx), UiComponents.labeledField("Lote", txtLote)),
                btnAddVac, tblVac);
        boxVac.setPadding(new Insets(12));

        tabs.getTabs().addAll(
                new Tab("Diagnósticos", boxDiag),
                new Tab("Tratamientos", boxTrat),
                new Tab("Vacunaciones", boxVac)
        );
        tabs.setPrefSize(660, 420);
        dialog.getDialogPane().setContent(tabs);
        dialog.showAndWait();
    }
}
