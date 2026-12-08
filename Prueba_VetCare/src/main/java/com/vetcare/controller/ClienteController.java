package com.vetcare.controller;

import com.vetcare.config.AccessControl;
import com.vetcare.dao.ClienteDAO;
import com.vetcare.model.Cliente;
import com.vetcare.util.AlertUtil;
import com.vetcare.util.AppIconUtil;
import com.vetcare.view.ClienteView;
import com.vetcare.view.UiComponents;
import javafx.collections.FXCollections;
import javafx.collections.ObservableList;
import javafx.geometry.Insets;
import javafx.scene.control.ButtonBar;
import javafx.scene.control.ButtonType;
import javafx.scene.control.Dialog;
import javafx.scene.control.TextArea;
import javafx.scene.control.TextField;
import javafx.scene.layout.HBox;
import javafx.scene.layout.VBox;

public class ClienteController {

    private final ClienteView view;
    private final ClienteDAO dao = new ClienteDAO();
    private final ObservableList<Cliente> data = FXCollections.observableArrayList();

    public ClienteController(ClienteView view) {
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
            Cliente sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección", "Selecciona un cliente para editar.");
                return;
            }
            abrirFormulario(sel);
        });
        view.getBtnEliminar().setOnAction(e -> {
            if (!AccessControl.verificarPermisoConAlerta(AccessControl.puedeDesactivarRegistrosGenerales(), "desactivar clientes")) {
                return;
            }
            Cliente sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección", "Selecciona un cliente para desactivar.");
                return;
            }
            if (AlertUtil.confirm("Eliminado Lógico", "¿Desactivar al cliente " + sel.getNombreCompleto() + "?")) {
                try {
                    dao.eliminar(sel.getNumIdentidad());
                    cargar();
                } catch (Exception ex) {
                    AlertUtil.sqlError("desactivar cliente", ex);
                }
            }
        });
        view.getBtnRestaurar().setOnAction(e -> {
            if (!AccessControl.verificarPermisoConAlerta(AccessControl.puedeDesactivarRegistrosGenerales(), "restaurar clientes")) {
                return;
            }
            Cliente sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección", "Selecciona un cliente inactivo para restaurar.");
                return;
            }
            try {
                dao.restaurar(sel.getNumIdentidad());
                cargar();
            } catch (Exception ex) {
                AlertUtil.sqlError("restaurar cliente", ex);
            }
        });

        cargar();
    }

    public void cargar() {
        try {
            boolean incluirInactivos = AccessControl.puedeDesactivarRegistrosGenerales() && view.getChkInactivos().isSelected();
            data.setAll(dao.listar(incluirInactivos));
        } catch (Exception ex) {
            AlertUtil.sqlError("cargar clientes", ex);
        }
    }

    private void buscar() {
        String termino = view.getTxtBuscar().getText().trim();
        boolean incluirInactivos = AccessControl.puedeDesactivarRegistrosGenerales() && view.getChkInactivos().isSelected();
        try {
            if (termino.isEmpty()) {
                data.setAll(dao.listar(incluirInactivos));
            } else {
                data.setAll(dao.buscar(termino, incluirInactivos));
            }
        } catch (Exception ex) {
            AlertUtil.sqlError("buscar clientes", ex);
        }
    }

    private void abrirFormulario(Cliente existente) {
        boolean esNuevo = (existente == null);
        Dialog<Cliente> dialog = new Dialog<>();
        AppIconUtil.configurarDialogo(dialog);
        dialog.setTitle(esNuevo ? "Registrar Cliente" : "Editar Cliente");
        ButtonType btnGuardar = new ButtonType("Guardar", ButtonBar.ButtonData.OK_DONE);
        dialog.getDialogPane().getButtonTypes().addAll(btnGuardar, ButtonType.CANCEL);

        TextField txtDni = new TextField(esNuevo ? "" : existente.getNumIdentidad());
        txtDni.setPromptText("Ej. 0801199512345 (13 dígitos)");
        txtDni.setDisable(!esNuevo);

        TextField txtNombre = new TextField(esNuevo ? "" : existente.getNombre());
        TextField txtApellidos = new TextField(esNuevo ? "" : existente.getApellidos());
        TextField txtTel = new TextField(esNuevo ? "" : existente.getTelefono());
        txtTel.setPromptText("Ej. 9988-7766");
        TextField txtCorreo = new TextField(esNuevo || existente.getCorreo() == null ? "" : existente.getCorreo());
        TextArea txtDir = new TextArea(esNuevo || existente.getDireccion() == null ? "" : existente.getDireccion());
        txtDir.setPrefRowCount(2);

        VBox content = new VBox(10,
                UiComponents.labeledField("Número de Identidad *", txtDni),
                new HBox(10, UiComponents.labeledField("Nombres *", txtNombre), UiComponents.labeledField("Apellidos *", txtApellidos)),
                new HBox(10, UiComponents.labeledField("Teléfono *", txtTel), UiComponents.labeledField("Correo Electrónico", txtCorreo)),
                UiComponents.labeledField("Dirección", txtDir)
        );
        content.setPadding(new Insets(14));
        content.setPrefWidth(460);
        dialog.getDialogPane().setContent(content);

        dialog.setResultConverter(btn -> {
            if (btn == btnGuardar) {
                Cliente c = new Cliente();
                c.setNumIdentidad(esNuevo ? txtDni.getText().trim() : existente.getNumIdentidad());
                c.setNombre(txtNombre.getText().trim());
                c.setApellidos(txtApellidos.getText().trim());
                c.setTelefono(txtTel.getText().trim());
                c.setCorreo(txtCorreo.getText().trim());
                c.setDireccion(txtDir.getText().trim());
                return c;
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
                AlertUtil.sqlError("guardar cliente", ex);
            }
        });
    }
}
