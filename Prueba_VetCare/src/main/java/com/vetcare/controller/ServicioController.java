package com.vetcare.controller;

import com.vetcare.config.AccessControl;
import com.vetcare.dao.ServicioDAO;
import com.vetcare.model.Servicio;
import com.vetcare.util.AlertUtil;
import com.vetcare.util.AppIconUtil;
import com.vetcare.view.ServicioView;
import com.vetcare.view.UiComponents;
import javafx.collections.FXCollections;
import javafx.collections.ObservableList;
import javafx.collections.transformation.FilteredList;
import javafx.geometry.Insets;
import javafx.scene.control.ButtonBar;
import javafx.scene.control.ButtonType;
import javafx.scene.control.Dialog;
import javafx.scene.control.TextArea;
import javafx.scene.control.TextField;
import javafx.scene.layout.VBox;

import java.math.BigDecimal;

public class ServicioController {

    private final ServicioView view;
    private final ServicioDAO dao = new ServicioDAO();
    private final ObservableList<Servicio> master = FXCollections.observableArrayList();
    private final FilteredList<Servicio> filtered;

    public ServicioController(ServicioView view) {
        this.view = view;
        this.filtered = new FilteredList<>(master, s -> true);
        view.getTabla().setItems(filtered);

        boolean puedeModificar = AccessControl.puedeModificarServicios();
        if (!puedeModificar) {
            ocultarControl(view.getBtnNuevo());
            ocultarControl(view.getBtnEditar());
            ocultarControl(view.getBtnEliminar());
            ocultarControl(view.getBtnRestaurar());
            ocultarControl(view.getChkInactivos());
        }

        view.getBtnRefrescar().setOnAction(e -> cargar());
        view.getChkInactivos().setOnAction(e -> cargar());
        view.getTxtBuscar().textProperty().addListener((o, ov, nv) -> {
            String t = nv == null ? "" : nv.trim().toLowerCase();
            filtered.setPredicate(s -> t.isEmpty()
                    || s.getNombreServicio().toLowerCase().contains(t)
                    || (s.getDescripcion() != null && s.getDescripcion().toLowerCase().contains(t)));
        });
        view.getBtnNuevo().setOnAction(e -> {
            if (!AccessControl.verificarPermisoConAlerta(AccessControl.puedeModificarServicios(), "registrar servicios")) {
                return;
            }
            abrirFormulario(null);
        });
        view.getBtnEditar().setOnAction(e -> {
            if (!AccessControl.verificarPermisoConAlerta(AccessControl.puedeModificarServicios(), "editar servicios")) {
                return;
            }
            Servicio sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección", "Selecciona un servicio.");
                return;
            }
            abrirFormulario(sel);
        });
        view.getBtnEliminar().setOnAction(e -> {
            if (!AccessControl.verificarPermisoConAlerta(AccessControl.puedeModificarServicios(), "desactivar servicios")) {
                return;
            }
            Servicio sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                return;
            }
            if (AlertUtil.confirm("Eliminado Lógico", "¿Desactivar el servicio '" + sel.getNombreServicio() + "'?")) {
                try {
                    dao.eliminar(sel.getIdServicio());
                    cargar();
                } catch (Exception ex) {
                    AlertUtil.sqlError("desactivar servicio", ex);
                }
            }
        });
        view.getBtnRestaurar().setOnAction(e -> {
            if (!AccessControl.verificarPermisoConAlerta(AccessControl.puedeModificarServicios(), "restaurar servicios")) {
                return;
            }
            Servicio sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                return;
            }
            try {
                dao.restaurar(sel.getIdServicio());
                cargar();
            } catch (Exception ex) {
                AlertUtil.sqlError("restaurar servicio", ex);
            }
        });

        cargar();
    }

    private void ocultarControl(javafx.scene.Node node) {
        node.setVisible(false);
        node.setManaged(false);
    }

    public void cargar() {
        try {
            boolean incluirInactivos = AccessControl.puedeModificarServicios() && view.getChkInactivos().isSelected();
            master.setAll(dao.listar(incluirInactivos));
        } catch (Exception ex) {
            AlertUtil.sqlError("cargar servicios", ex);
        }
    }

    private void abrirFormulario(Servicio existente) {
        boolean esNuevo = (existente == null);
        Dialog<Servicio> dialog = new Dialog<>();
        AppIconUtil.configurarDialogo(dialog);
        dialog.setTitle(esNuevo ? "Nuevo Servicio" : "Editar Servicio");
        ButtonType btnGuardar = new ButtonType("Guardar", ButtonBar.ButtonData.OK_DONE);
        dialog.getDialogPane().getButtonTypes().addAll(btnGuardar, ButtonType.CANCEL);

        TextField txtNom = new TextField(esNuevo ? "" : existente.getNombreServicio());
        TextField txtPrecio = new TextField(esNuevo ? "" : existente.getPrecio().toPlainString());
        txtPrecio.setPromptText("Ej. 450.00");
        TextArea txtDesc = new TextArea(esNuevo || existente.getDescripcion() == null ? "" : existente.getDescripcion());
        txtDesc.setPrefRowCount(3);

        VBox content = new VBox(10,
                UiComponents.labeledField("Nombre del servicio *", txtNom),
                UiComponents.labeledField("Precio (L.) *", txtPrecio),
                UiComponents.labeledField("Descripción", txtDesc)
        );
        content.setPadding(new Insets(14));
        content.setPrefWidth(390);
        dialog.getDialogPane().setContent(content);

        dialog.setResultConverter(btn -> {
            if (btn == btnGuardar) {
                try {
                    Servicio s = new Servicio();
                    if (!esNuevo) {
                        s.setIdServicio(existente.getIdServicio());
                    }
                    s.setNombreServicio(txtNom.getText().trim());
                    s.setPrecio(new BigDecimal(txtPrecio.getText().trim()));
                    s.setDescripcion(txtDesc.getText().trim());
                    return s;
                } catch (NumberFormatException nfe) {
                    AlertUtil.warning("Precio inválido", "Ingresa un monto numérico válido.");
                    return null;
                }
            }
            return null;
        });

        dialog.showAndWait().ifPresent(s -> {
            try {
                if (esNuevo) {
                    dao.insertar(s);
                } else {
                    dao.actualizar(s);
                }
                cargar();
            } catch (Exception ex) {
                AlertUtil.sqlError("guardar servicio", ex);
            }
        });
    }
}
