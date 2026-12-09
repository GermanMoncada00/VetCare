package com.vetcare.controller;

import com.vetcare.config.AccessControl;
import com.vetcare.config.SessionManager;
import com.vetcare.dao.CatalogoDAO;
import com.vetcare.dao.CatalogoTipo;
import com.vetcare.dao.CitaDAO;
import com.vetcare.dao.PacienteDAO;
import com.vetcare.dao.PersonalDAO;
import com.vetcare.model.CatalogoItem;
import com.vetcare.model.Cita;
import com.vetcare.model.Paciente;
import com.vetcare.model.Veterinario;
import com.vetcare.util.AlertUtil;
import com.vetcare.util.AppIconUtil;
import com.vetcare.view.CitaView;
import com.vetcare.view.UiComponents;
import javafx.collections.FXCollections;
import javafx.collections.ObservableList;
import javafx.collections.transformation.FilteredList;
import javafx.geometry.Insets;
import javafx.scene.control.ButtonBar;
import javafx.scene.control.ButtonType;
import javafx.scene.control.ComboBox;
import javafx.scene.control.DatePicker;
import javafx.scene.control.Dialog;
import javafx.scene.control.TextArea;
import javafx.scene.control.TextField;
import javafx.scene.layout.HBox;
import javafx.scene.layout.VBox;

import java.time.LocalDate;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.List;

public class CitaController {

    private final CitaView view;
    private final CitaDAO dao = new CitaDAO();
    private final PacienteDAO pacienteDAO = new PacienteDAO();
    private final PersonalDAO personalDAO = new PersonalDAO();
    private final CatalogoDAO catalogoDAO = new CatalogoDAO();
    private final ObservableList<Cita> master = FXCollections.observableArrayList();
    private final FilteredList<Cita> filtered;

    public CitaController(CitaView view) {
        this.view = view;
        this.filtered = new FilteredList<>(master, c -> true);
        view.getTabla().setItems(filtered);

        configurarSegunRol();

        view.getBtnRefrescar().setOnAction(e -> cargar());
        view.getChkInactivos().setOnAction(e -> cargar());
        view.getChkSoloPendientes().setOnAction(e -> aplicarFiltros());
        view.getTxtBuscar().textProperty().addListener((o, ov, nv) -> aplicarFiltros());

        view.getBtnNuevo().setOnAction(e -> abrirFormulario(null));
        view.getBtnEditar().setOnAction(e -> {
            Cita sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección", "Selecciona una cita para editar.");
                return;
            }
            if (!puedeGestionarCita(sel)) {
                return;
            }
            abrirFormulario(sel);
        });
        view.getBtnEliminar().setOnAction(e -> {
            Cita sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección", "Selecciona una cita para desactivar.");
                return;
            }
            if (!puedeGestionarCita(sel)) {
                return;
            }
            if (AlertUtil.confirm("Eliminado Lógico", "¿Desactivar la cita #" + sel.getIdCita() + " de " + sel.getNombrePaciente() + "?")) {
                try {
                    dao.eliminar(sel.getIdCita());
                    cargar();
                } catch (Exception ex) {
                    AlertUtil.sqlError("desactivar cita", ex);
                }
            }
        });
        view.getBtnRestaurar().setOnAction(e -> {
            Cita sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección", "Selecciona una cita inactiva para restaurar.");
                return;
            }
            if (!puedeGestionarCita(sel)) {
                return;
            }
            try {
                dao.restaurar(sel.getIdCita());
                cargar();
            } catch (Exception ex) {
                AlertUtil.sqlError("restaurar cita", ex);
            }
        });

        cargar();
    }

    private void configurarSegunRol() {
        if (AccessControl.isVeterinario()) {
            String nombre = SessionManager.haySesionActiva()
                    ? SessionManager.getUsuarioActual().getNombreCompleto()
                    : "";
            view.getLblTitulo().setText("Mis Citas Pendientes");
            view.getLblSubtitulo().setText("Mostrando únicamente las citas asignadas a " + nombre);
            view.getChkSoloPendientes().setSelected(true);
        } else if (AccessControl.isRecepcionista()) {
            view.getLblTitulo().setText("Citas");
            view.getLblSubtitulo().setText("Registro, consulta, reprogramación y cancelación de citas programadas");
        }
    }

    private boolean puedeGestionarCita(Cita c) {
        if (AccessControl.isVeterinario()) {
            Integer idVet = AccessControl.getIdVeterinarioSesion();
            if (idVet == null || c.getIdVeterinario() != idVet) {
                AlertUtil.warning("Acceso denegado", "Solo puedes gestionar las citas asignadas a tu usuario.");
                return false;
            }
        }
        return true;
    }

    private void aplicarFiltros() {
        String t = view.getTxtBuscar().getText() == null ? "" : view.getTxtBuscar().getText().trim().toLowerCase();
        boolean soloPend = view.getChkSoloPendientes().isSelected();

        filtered.setPredicate(c -> {
            if (soloPend && !c.isBloqueaHorario()) {
                return false;
            }
            if (t.isEmpty()) {
                return true;
            }
            return c.getNombrePaciente().toLowerCase().contains(t)
                    || c.getNombreCliente().toLowerCase().contains(t)
                    || c.getNombreVeterinario().toLowerCase().contains(t)
                    || c.getEstadoCita().toLowerCase().contains(t)
                    || c.getMotivo().toLowerCase().contains(t);
        });
    }

    public void cargar() {
        try {
            master.setAll(dao.listarSegunSesion(view.getChkInactivos().isSelected()));
            aplicarFiltros();
        } catch (Exception ex) {
            AlertUtil.sqlError("cargar citas", ex);
        }
    }

    private void abrirFormulario(Cita existente) {
        boolean esNuevo = (existente == null);
        try {
            List<Paciente> pacientes = pacienteDAO.listar(false);
            List<Veterinario> veterinarios = personalDAO.listarVeterinarios(false);
            List<CatalogoItem> estados = catalogoDAO.listar(CatalogoTipo.ESTADO_CITA, false);

            if (AccessControl.isVeterinario()) {
                Integer idVetSesion = AccessControl.getIdVeterinarioSesion();
                if (idVetSesion == null) {
                    AlertUtil.warning("Veterinario no vinculado",
                            "Tu usuario tiene rol VETERINARIO pero no tiene un registro de veterinario activo vinculado.");
                    return;
                }
                veterinarios = veterinarios.stream()
                        .filter(v -> v.getIdVeterinario() == idVetSesion)
                        .toList();
            }

            if (pacientes.isEmpty() || veterinarios.isEmpty() || estados.isEmpty()) {
                AlertUtil.warning("Datos faltantes",
                        "Asegúrate de tener registrados pacientes, veterinarios y estados de cita antes de agendar.");
                return;
            }

            Dialog<Cita> dialog = new Dialog<>();
            AppIconUtil.configurarDialogo(dialog);
            dialog.setTitle(esNuevo ? "Agendar Nueva Cita" : "Editar Cita #" + existente.getIdCita());
            ButtonType btnGuardar = new ButtonType("Guardar", ButtonBar.ButtonData.OK_DONE);
            dialog.getDialogPane().getButtonTypes().addAll(btnGuardar, ButtonType.CANCEL);

            DatePicker dpFecha = new DatePicker(esNuevo ? LocalDate.now() : existente.getFechaCita());
            ComboBox<String> cmbHora = new ComboBox<>(FXCollections.observableArrayList(
                    "08:00", "08:30", "09:00", "09:30", "10:00", "10:30", "11:00", "11:30",
                    "13:00", "13:30", "14:00", "14:30", "15:00", "15:30", "16:00", "16:30", "17:00"
            ));
            cmbHora.setEditable(true);
            cmbHora.setValue(esNuevo || existente.getHoraCita() == null
                    ? "09:00"
                    : existente.getHoraCita().format(DateTimeFormatter.ofPattern("HH:mm")));
            cmbHora.setMaxWidth(Double.MAX_VALUE);

            ComboBox<Paciente> cmbPac = new ComboBox<>(FXCollections.observableArrayList(pacientes));
            cmbPac.setMaxWidth(Double.MAX_VALUE);
            ComboBox<Veterinario> cmbVet = new ComboBox<>(FXCollections.observableArrayList(veterinarios));
            cmbVet.setMaxWidth(Double.MAX_VALUE);
            if (AccessControl.isVeterinario()) {
                cmbVet.setDisable(true);
            }
            ComboBox<CatalogoItem> cmbEst = new ComboBox<>(FXCollections.observableArrayList(estados));
            cmbEst.setMaxWidth(Double.MAX_VALUE);

            TextField txtMotivo = new TextField(esNuevo ? "" : existente.getMotivo());
            TextArea txtObs = new TextArea(esNuevo || existente.getObservaciones() == null ? "" : existente.getObservaciones());
            txtObs.setPrefRowCount(2);

            if (esNuevo) {
                cmbPac.getSelectionModel().selectFirst();
                cmbVet.getSelectionModel().selectFirst();
                cmbEst.getSelectionModel().selectFirst();
            } else {
                pacientes.stream().filter(p -> p.getCodigoPaciente().equals(existente.getCodigoPaciente())).findFirst().ifPresent(cmbPac::setValue);
                veterinarios.stream().filter(v -> v.getIdVeterinario() == existente.getIdVeterinario()).findFirst().ifPresent(cmbVet::setValue);
                estados.stream().filter(es -> es.getId() == existente.getIdEstadoCita()).findFirst().ifPresent(cmbEst::setValue);
            }

            VBox content = new VBox(10,
                    new HBox(10, UiComponents.labeledField("Fecha *", dpFecha), UiComponents.labeledField("Hora (HH:mm) *", cmbHora)),
                    UiComponents.labeledField("Paciente *", cmbPac),
                    new HBox(10, UiComponents.labeledField("Veterinario *", cmbVet), UiComponents.labeledField("Estado *", cmbEst)),
                    UiComponents.labeledField("Motivo *", txtMotivo),
                    UiComponents.labeledField("Observaciones", txtObs)
            );
            content.setPadding(new Insets(14));
            content.setPrefWidth(490);
            dialog.getDialogPane().setContent(content);

            dialog.setResultConverter(btn -> {
                if (btn == btnGuardar) {
                    if (dpFecha.getValue() == null) {
                        AlertUtil.warning("Fecha requerida", "Selecciona la fecha de la cita.");
                        return null;
                    }
                    if (cmbPac.getValue() == null || cmbVet.getValue() == null || cmbEst.getValue() == null) {
                        AlertUtil.warning("Campos requeridos", "Selecciona paciente, veterinario y estado de cita activos.");
                        return null;
                    }
                    try {
                        Cita c = new Cita();
                        if (!esNuevo) {
                            c.setIdCita(existente.getIdCita());
                        }
                        c.setFechaCita(dpFecha.getValue());
                        String horaTxt = cmbHora.getEditor().getText().trim();
                        LocalTime horaParsed;
                        try {
                            horaParsed = LocalTime.parse(horaTxt, DateTimeFormatter.ofPattern("H:mm"));
                        } catch (Exception ignored) {
                            horaParsed = LocalTime.parse(horaTxt);
                        }
                        c.setHoraCita(horaParsed);
                        c.setMotivo(txtMotivo.getText().trim());
                        c.setObservaciones(txtObs.getText().trim());
                        c.setCodigoPaciente(cmbPac.getValue().getCodigoPaciente());
                        c.setIdVeterinario(cmbVet.getValue().getIdVeterinario());
                        c.setIdEstadoCita(cmbEst.getValue().getId());
                        c.setIdUsuario(SessionManager.haySesionActiva() ? SessionManager.getUsuarioActual().getIdUsuario() : 1L);
                        return c;
                    } catch (Exception parseEx) {
                        AlertUtil.warning("Hora inválida", "Usa formato HH:mm (ejemplo: 09:30 o 14:00).");
                        return null;
                    }
                }
                return null;
            });

            dialog.showAndWait().ifPresent(c -> {
                try {
                    if (esNuevo) {
                        dao.insertar(c);
                    } else {
                        dao.actualizar(c);
                    }
                    cargar();
                } catch (Exception ex) {
                    AlertUtil.sqlError("guardar cita", ex);
                }
            });
        } catch (Exception ex) {
            AlertUtil.sqlError("abrir formulario de cita", ex);
        }
    }
}
