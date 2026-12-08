package com.vetcare.controller;

import com.vetcare.config.AccessControl;
import com.vetcare.dao.CatalogoDAO;
import com.vetcare.dao.CatalogoTipo;
import com.vetcare.dao.ClienteDAO;
import com.vetcare.dao.PacienteDAO;
import com.vetcare.model.CatalogoItem;
import com.vetcare.model.Cliente;
import com.vetcare.model.Paciente;
import com.vetcare.util.AlertUtil;
import com.vetcare.util.AppIconUtil;
import com.vetcare.view.PacienteView;
import com.vetcare.view.UiComponents;
import javafx.collections.FXCollections;
import javafx.collections.ObservableList;
import javafx.geometry.Insets;
import javafx.scene.control.ButtonBar;
import javafx.scene.control.ButtonType;
import javafx.scene.control.CheckBox;
import javafx.scene.control.ComboBox;
import javafx.scene.control.DatePicker;
import javafx.scene.control.Dialog;
import javafx.scene.control.TextArea;
import javafx.scene.control.TextField;
import javafx.scene.layout.HBox;
import javafx.scene.layout.VBox;

import java.math.BigDecimal;
import java.util.List;

public class PacienteController {

    private final PacienteView view;
    private final PacienteDAO dao = new PacienteDAO();
    private final ClienteDAO clienteDAO = new ClienteDAO();
    private final CatalogoDAO catalogoDAO = new CatalogoDAO();
    private final ObservableList<Paciente> data = FXCollections.observableArrayList();

    public PacienteController(PacienteView view) {
        this.view = view;
        view.getTabla().setItems(data);

        if (!AccessControl.puedeDesactivarRegistrosGenerales()) {
            view.getBtnEliminar().setVisible(false);
            view.getBtnEliminar().setManaged(false);
            view.getBtnRestaurar().setVisible(false);
            view.getBtnRestaurar().setManaged(false);
            view.getChkInactivos().setVisible(false);
            view.getChkInactivos().setManaged(false);
        }

        view.getBtnRefrescar().setOnAction(e -> cargar());
        view.getChkInactivos().setOnAction(e -> cargar());
        view.getTxtBuscar().textProperty().addListener((o, ov, nv) -> buscar());
        view.getBtnNuevo().setOnAction(e -> abrirFormulario(null));
        view.getBtnEditar().setOnAction(e -> {
            Paciente sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección", "Selecciona un paciente para editar.");
                return;
            }
            try {
                Paciente completo = dao.obtenerPorId(sel.getCodigoPaciente());
                abrirFormulario(completo != null ? completo : sel);
            } catch (Exception ex) {
                AlertUtil.sqlError("obtener datos del paciente", ex);
            }
        });
        view.getBtnEliminar().setOnAction(e -> {
            if (!AccessControl.verificarPermisoConAlerta(AccessControl.puedeDesactivarRegistrosGenerales(), "desactivar pacientes")) {
                return;
            }
            Paciente sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección", "Selecciona un paciente para desactivar.");
                return;
            }
            if (AlertUtil.confirm("Eliminado Lógico", "¿Desactivar al paciente '" + sel.getNombre() + "' (" + sel.getCodigoPaciente() + ")?")) {
                try {
                    dao.eliminar(sel.getCodigoPaciente());
                    cargar();
                } catch (Exception ex) {
                    AlertUtil.sqlError("desactivar paciente", ex);
                }
            }
        });
        view.getBtnRestaurar().setOnAction(e -> {
            if (!AccessControl.verificarPermisoConAlerta(AccessControl.puedeDesactivarRegistrosGenerales(), "restaurar pacientes")) {
                return;
            }
            Paciente sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección", "Selecciona un paciente inactivo para restaurar.");
                return;
            }
            try {
                dao.restaurar(sel.getCodigoPaciente());
                cargar();
            } catch (Exception ex) {
                AlertUtil.sqlError("restaurar paciente", ex);
            }
        });

        cargar();
    }

    public void cargar() {
        try {
            boolean incluirInactivos = AccessControl.puedeDesactivarRegistrosGenerales() && view.getChkInactivos().isSelected();
            data.setAll(dao.listar(incluirInactivos));
        } catch (Exception ex) {
            AlertUtil.sqlError("cargar pacientes", ex);
        }
    }

    private void buscar() {
        String t = view.getTxtBuscar().getText().trim();
        boolean incluirInactivos = AccessControl.puedeDesactivarRegistrosGenerales() && view.getChkInactivos().isSelected();
        try {
            if (t.isEmpty()) {
                data.setAll(dao.listar(incluirInactivos));
            } else {
                data.setAll(dao.buscar(t, incluirInactivos));
            }
        } catch (Exception ex) {
            AlertUtil.sqlError("buscar pacientes", ex);
        }
    }

    private void abrirFormulario(Paciente existente) {
        boolean esNuevo = (existente == null);
        try {
            List<Cliente> clientes = clienteDAO.listar(false);
            List<CatalogoItem> especies = catalogoDAO.listar(CatalogoTipo.ESPECIE, false);
            List<CatalogoItem> sexos = catalogoDAO.listar(CatalogoTipo.SEXO, false);
            List<CatalogoItem> colores = catalogoDAO.listar(CatalogoTipo.COLOR, false);
            List<CatalogoItem> esterilizaciones = catalogoDAO.listar(CatalogoTipo.ESTADO_ESTERILIZACION, false);
            List<CatalogoItem> estadosPac = catalogoDAO.listar(CatalogoTipo.ESTADO_PACIENTE, false);

            if (clientes.isEmpty() || especies.isEmpty() || sexos.isEmpty() || colores.isEmpty()
                    || esterilizaciones.isEmpty() || estadosPac.isEmpty()) {
                AlertUtil.warning("Catálogos incompletos",
                        "Primero registra al menos un cliente y los catálogos básicos (Especie, Raza, Sexo, Color, Esterilización y Estado Paciente) en Mantenimiento.");
                return;
            }

            Dialog<Paciente> dialog = new Dialog<>();
            AppIconUtil.configurarDialogo(dialog);
            dialog.setTitle(esNuevo ? "Registrar Paciente" : "Editar Paciente " + existente.getCodigoPaciente());
            ButtonType btnGuardar = new ButtonType("Guardar", ButtonBar.ButtonData.OK_DONE);
            dialog.getDialogPane().getButtonTypes().addAll(btnGuardar, ButtonType.CANCEL);

            TextField txtCodigo = new TextField(esNuevo ? "" : existente.getCodigoPaciente());
            txtCodigo.setPromptText("Dejar vacío para autogenerar (PAC0001)");
            txtCodigo.setDisable(!esNuevo);

            TextField txtNombre = new TextField(esNuevo ? "" : existente.getNombre());
            TextField txtApellido = new TextField(esNuevo || existente.getApellido() == null ? "" : existente.getApellido());
            DatePicker dpNac = new DatePicker(esNuevo ? null : existente.getFechaNacimiento());
            CheckBox chkEst = new CheckBox("Fecha estimada");
            chkEst.setSelected(!esNuevo && existente.isNacimientoEstimado());
            TextField txtPeso = new TextField(esNuevo || existente.getPesoKg() == null ? "" : existente.getPesoKg().toPlainString());
            txtPeso.setPromptText("Ej. 12.50");
            TextArea txtDesc = new TextArea(esNuevo || existente.getDescripcion() == null ? "" : existente.getDescripcion());
            txtDesc.setPrefRowCount(2);

            ComboBox<Cliente> cmbCliente = new ComboBox<>(FXCollections.observableArrayList(clientes));
            cmbCliente.setMaxWidth(Double.MAX_VALUE);

            ComboBox<CatalogoItem> cmbEspecie = new ComboBox<>(FXCollections.observableArrayList(especies));
            cmbEspecie.setMaxWidth(Double.MAX_VALUE);
            ComboBox<CatalogoItem> cmbRaza = new ComboBox<>();
            cmbRaza.setMaxWidth(Double.MAX_VALUE);

            javafx.scene.control.Label lblRazaDinamica = new javafx.scene.control.Label("Raza *");
            lblRazaDinamica.getStyleClass().add("form-label");

            cmbEspecie.valueProperty().addListener((o, ov, esp) -> {
                if (esp != null) {
                    String clas = RazaController.etiquetaClasificacionParaEspecie(esp.getNombre());
                    lblRazaDinamica.setText(("Razas".equals(clas) ? "Raza" : "Tipo / Variedad") + " *");
                    try {
                        List<CatalogoItem> razas = catalogoDAO.listarRazasPorEspecie(esp.getId(), false);
                        razas.sort((a, b) -> String.CASE_INSENSITIVE_ORDER.compare(a.getNombre(), b.getNombre()));
                        cmbRaza.setItems(FXCollections.observableArrayList(razas));
                        if (!razas.isEmpty()) {
                            cmbRaza.getSelectionModel().selectFirst();
                        } else {
                            cmbRaza.setValue(null);
                        }
                    } catch (Exception ex) {
                        AlertUtil.sqlError("cargar razas", ex);
                    }
                }
            });

            ComboBox<CatalogoItem> cmbSexo = new ComboBox<>(FXCollections.observableArrayList(sexos));
            cmbSexo.setMaxWidth(Double.MAX_VALUE);
            ComboBox<CatalogoItem> cmbColor = new ComboBox<>(FXCollections.observableArrayList(colores));
            cmbColor.setMaxWidth(Double.MAX_VALUE);
            ComboBox<CatalogoItem> cmbEsteril = new ComboBox<>(FXCollections.observableArrayList(esterilizaciones));
            cmbEsteril.setMaxWidth(Double.MAX_VALUE);
            ComboBox<CatalogoItem> cmbEstPac = new ComboBox<>(FXCollections.observableArrayList(estadosPac));
            cmbEstPac.setMaxWidth(Double.MAX_VALUE);

            if (esNuevo) {
                cmbCliente.getSelectionModel().selectFirst();
                cmbEspecie.getSelectionModel().selectFirst();
                cmbSexo.getSelectionModel().selectFirst();
                cmbColor.getSelectionModel().selectFirst();
                cmbEsteril.getSelectionModel().selectFirst();
                cmbEstPac.getSelectionModel().selectFirst();
            } else {
                clientes.stream().filter(c -> c.getNumIdentidad().equals(existente.getIdCliente())).findFirst().ifPresent(cmbCliente::setValue);
                especies.stream().filter(sp -> sp.getId() == existente.getIdEspecie()).findFirst().ifPresent(cmbEspecie::setValue);
                cmbRaza.getItems().stream().filter(r -> r.getId() == existente.getIdRaza()).findFirst().ifPresent(cmbRaza::setValue);
                sexos.stream().filter(s -> s.getId() == existente.getIdSexo()).findFirst().ifPresent(cmbSexo::setValue);
                colores.stream().filter(c -> c.getId() == existente.getIdColor()).findFirst().ifPresent(cmbColor::setValue);
                esterilizaciones.stream().filter(es -> es.getId() == existente.getIdEstadoEsterilizacion()).findFirst().ifPresent(cmbEsteril::setValue);
                estadosPac.stream().filter(ep -> ep.getId() == existente.getIdEstadoPaciente()).findFirst().ifPresent(cmbEstPac::setValue);
            }

            VBox boxRaza = new VBox(4, lblRazaDinamica, cmbRaza);
            javafx.scene.layout.HBox.setHgrow(boxRaza, javafx.scene.layout.Priority.ALWAYS);

            VBox content = new VBox(10,
                    new HBox(10, UiComponents.labeledField("Código", txtCodigo), UiComponents.labeledField("Propietario *", cmbCliente)),
                    new HBox(10, UiComponents.labeledField("Nombre *", txtNombre), UiComponents.labeledField("Apellido", txtApellido)),
                    new HBox(10, UiComponents.labeledField("Especie *", cmbEspecie), boxRaza),
                    new HBox(10, UiComponents.labeledField("Sexo *", cmbSexo), UiComponents.labeledField("Color *", cmbColor)),
                    new HBox(10, UiComponents.labeledField("Esterilización *", cmbEsteril), UiComponents.labeledField("Estado Clínico *", cmbEstPac)),
                    new HBox(10, UiComponents.labeledField("Fecha Nacimiento", dpNac), UiComponents.labeledField("Peso (kg)", txtPeso)),
                    chkEst,
                    UiComponents.labeledField("Observaciones / Descripción", txtDesc)
            );
            content.setPadding(new Insets(14));
            content.setPrefWidth(540);
            dialog.getDialogPane().setContent(content);

            dialog.setResultConverter(btn -> {
                if (btn == btnGuardar) {
                    if (cmbCliente.getValue() == null || cmbEspecie.getValue() == null || cmbRaza.getValue() == null
                            || cmbSexo.getValue() == null || cmbColor.getValue() == null
                            || cmbEsteril.getValue() == null || cmbEstPac.getValue() == null) {
                        AlertUtil.warning("Campos requeridos", "Completa todos los selectores obligatorios (incluyendo Especie y Raza/Variedad).");
                        return null;
                    }
                    if (cmbRaza.getValue().getFkId() != null && cmbRaza.getValue().getFkId() != cmbEspecie.getValue().getId()) {
                        AlertUtil.warning("Raza incompatible", "La raza o variedad seleccionada no corresponde a la especie elegida.");
                        return null;
                    }
                    try {
                        Paciente p = new Paciente();
                        p.setCodigoPaciente(esNuevo ? txtCodigo.getText().trim() : existente.getCodigoPaciente());
                        p.setNombre(txtNombre.getText().trim());
                        p.setApellido(txtApellido.getText().trim());
                        p.setFechaNacimiento(dpNac.getValue());
                        p.setNacimientoEstimado(chkEst.isSelected());
                        if (!txtPeso.getText().trim().isEmpty()) {
                            p.setPesoKg(new BigDecimal(txtPeso.getText().trim()));
                        } else {
                            p.setPesoKg(null);
                        }
                        p.setDescripcion(txtDesc.getText().trim());
                        p.setIdCliente(cmbCliente.getValue().getNumIdentidad());
                        p.setIdRaza(cmbRaza.getValue().getId());
                        p.setIdSexo(cmbSexo.getValue().getId());
                        p.setIdColor(cmbColor.getValue().getId());
                        p.setIdEstadoEsterilizacion(cmbEsteril.getValue().getId());
                        p.setIdEstadoPaciente(cmbEstPac.getValue().getId());
                        return p;
                    } catch (NumberFormatException nfe) {
                        AlertUtil.warning("Formato numérico", "Ingresa un peso numérico válido (ej. 12.50).");
                        return null;
                    }
                }
                return null;
            });

            dialog.showAndWait().ifPresent(p -> {
                try {
                    if (esNuevo) {
                        String codGen = dao.insertar(p);
                        AlertUtil.info("Paciente registrado", "Paciente creado con código: " + codGen);
                    } else {
                        dao.actualizar(p);
                    }
                    cargar();
                } catch (Exception ex) {
                    AlertUtil.sqlError("guardar paciente", ex);
                }
            });
        } catch (Exception ex) {
            AlertUtil.sqlError("abrir formulario de paciente", ex);
        }
    }
}
