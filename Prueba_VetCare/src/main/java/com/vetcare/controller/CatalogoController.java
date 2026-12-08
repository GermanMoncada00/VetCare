package com.vetcare.controller;

import com.vetcare.config.AccessControl;
import com.vetcare.dao.CatalogoDAO;
import com.vetcare.dao.CatalogoTipo;
import com.vetcare.model.CatalogoItem;
import com.vetcare.util.AlertUtil;
import com.vetcare.util.AppIconUtil;
import com.vetcare.view.CatalogoView;
import com.vetcare.view.UiComponents;
import javafx.collections.FXCollections;
import javafx.collections.ObservableList;
import javafx.collections.transformation.FilteredList;
import javafx.geometry.Insets;
import javafx.scene.control.ButtonBar;
import javafx.scene.control.ButtonType;
import javafx.scene.control.CheckBox;
import javafx.scene.control.ComboBox;
import javafx.scene.control.Dialog;
import javafx.scene.control.TextArea;
import javafx.scene.control.TextField;
import javafx.scene.layout.VBox;

import java.util.List;
import java.util.Optional;

public class CatalogoController {

    private final CatalogoView view;
    private final CatalogoTipo tipo;
    private final CatalogoDAO dao = new CatalogoDAO();
    private final ObservableList<CatalogoItem> masterData = FXCollections.observableArrayList();
    private final FilteredList<CatalogoItem> filteredData;

    public CatalogoController(CatalogoView view) {
        this.view = view;
        this.tipo = view.getTipo();
        this.filteredData = new FilteredList<>(masterData, item -> true);
        view.getTabla().setItems(filteredData);

        initEvents();
        cargar();
    }

    private void initEvents() {
        boolean puedeModificar = AccessControl.puedeModificarCatalogo(tipo);
        if (!puedeModificar) {
            ocultarControl(view.getBtnNuevo());
            ocultarControl(view.getBtnEditar());
            ocultarControl(view.getBtnEliminar());
            ocultarControl(view.getBtnRestaurar());
            ocultarControl(view.getChkInactivos());
        }

        view.getBtnRefrescar().setOnAction(e -> cargar());
        view.getChkInactivos().setOnAction(e -> cargar());
        view.getTxtBuscar().textProperty().addListener((obs, o, n) -> {
            String term = n == null ? "" : n.trim().toLowerCase();
            filteredData.setPredicate(item -> term.isEmpty()
                    || (item.getNombre() != null && item.getNombre().toLowerCase().contains(term))
                    || (item.getDescripcion() != null && item.getDescripcion().toLowerCase().contains(term))
                    || (item.getFkNombre() != null && item.getFkNombre().toLowerCase().contains(term)));
        });

        view.getBtnNuevo().setOnAction(e -> {
            if (!AccessControl.verificarPermisoConAlerta(AccessControl.puedeModificarCatalogo(tipo), "crear registros en " + tipo.titulo)) {
                return;
            }
            abrirFormulario(null);
        });
        view.getBtnEditar().setOnAction(e -> {
            if (!AccessControl.verificarPermisoConAlerta(AccessControl.puedeModificarCatalogo(tipo), "editar registros en " + tipo.titulo)) {
                return;
            }
            CatalogoItem sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección requerida", "Selecciona un registro de la tabla para editar.");
                return;
            }
            abrirFormulario(sel);
        });

        view.getBtnEliminar().setOnAction(e -> {
            if (!AccessControl.verificarPermisoConAlerta(AccessControl.puedeModificarCatalogo(tipo), "desactivar registros en " + tipo.titulo)) {
                return;
            }
            CatalogoItem sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección requerida", "Selecciona un registro para desactivar.");
                return;
            }
            if (AlertUtil.confirm("Eliminado Lógico", "¿Deseas desactivar '" + sel.getNombre() + "'?")) {
                try {
                    dao.eliminar(tipo, sel.getId());
                    cargar();
                } catch (Exception ex) {
                    AlertUtil.sqlError("desactivar el registro", ex);
                }
            }
        });

        view.getBtnRestaurar().setOnAction(e -> {
            if (!AccessControl.verificarPermisoConAlerta(AccessControl.puedeModificarCatalogo(tipo), "restaurar registros en " + tipo.titulo)) {
                return;
            }
            CatalogoItem sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección requerida", "Selecciona un registro inactivo para restaurar.");
                return;
            }
            try {
                dao.restaurar(tipo, sel.getId());
                cargar();
            } catch (Exception ex) {
                AlertUtil.sqlError("restaurar el registro", ex);
            }
        });
    }

    private void ocultarControl(javafx.scene.Node node) {
        node.setVisible(false);
        node.setManaged(false);
    }

    public void cargar() {
        try {
            boolean incluirInactivos = AccessControl.puedeModificarCatalogo(tipo) && view.getChkInactivos().isSelected();
            masterData.setAll(dao.listar(tipo, incluirInactivos));
        } catch (Exception ex) {
            AlertUtil.sqlError("cargar " + tipo.titulo, ex);
        }
    }

    private void abrirFormulario(CatalogoItem existente) {
        boolean esNuevo = (existente == null);
        Dialog<CatalogoItem> dialog = new Dialog<>();
        AppIconUtil.configurarDialogo(dialog);
        dialog.setTitle((esNuevo ? "Nuevo - " : "Editar - ") + tipo.titulo);

        ButtonType btnGuardar = new ButtonType("Guardar", ButtonBar.ButtonData.OK_DONE);
        dialog.getDialogPane().getButtonTypes().addAll(btnGuardar, ButtonType.CANCEL);

        TextField txtNombre = new TextField(esNuevo ? "" : existente.getNombre());
        TextArea txtDesc = new TextArea(esNuevo || existente.getDescripcion() == null ? "" : existente.getDescripcion());
        txtDesc.setPrefRowCount(3);
        txtDesc.setWrapText(true);

        CheckBox chkBloquea = new CheckBox("Este estado bloquea el horario del veterinario");
        chkBloquea.setSelected(esNuevo || Boolean.TRUE.equals(existente.getFlagExtra()));

        ComboBox<CatalogoItem> cmbFk = new ComboBox<>();
        cmbFk.setMaxWidth(Double.MAX_VALUE);

        VBox content = new VBox(12);
        content.setPadding(new Insets(14));
        content.setPrefWidth(380);
        content.getChildren().add(UiComponents.labeledField(tipo.labelNombre + " *", txtNombre));

        if (tipo.tieneFk()) {
            try {
                List<CatalogoItem> especies = dao.listar(CatalogoTipo.ESPECIE, false);
                cmbFk.getItems().setAll(especies);
                if (!esNuevo && existente.getFkId() != null) {
                    especies.stream().filter(sp -> sp.getId() == existente.getFkId()).findFirst().ifPresent(cmbFk::setValue);
                } else if (!especies.isEmpty()) {
                    cmbFk.getSelectionModel().selectFirst();
                }
            } catch (Exception ex) {
                AlertUtil.sqlError("cargar especies", ex);
            }
            content.getChildren().add(UiComponents.labeledField(tipo.labelFk + " *", cmbFk));
        }

        if (tipo.tieneDescripcion()) {
            content.getChildren().add(UiComponents.labeledField(tipo.labelDescripcion, txtDesc));
        }

        if (tipo.tieneBloqueaHorario) {
            content.getChildren().add(chkBloquea);
        }

        dialog.getDialogPane().setContent(content);
        dialog.setResultConverter(btn -> {
            if (btn == btnGuardar) {
                CatalogoItem item = new CatalogoItem();
                if (!esNuevo) {
                    item.setId(existente.getId());
                }
                item.setNombre(txtNombre.getText().trim());
                if (tipo.tieneDescripcion()) {
                    item.setDescripcion(txtDesc.getText().trim());
                }
                if (tipo.tieneFk()) {
                    CatalogoItem fk = cmbFk.getValue();
                    if (fk != null) {
                        item.setFkId(fk.getId());
                    }
                }
                if (tipo.tieneBloqueaHorario) {
                    item.setFlagExtra(chkBloquea.isSelected());
                }
                return item;
            }
            return null;
        });

        Optional<CatalogoItem> res = dialog.showAndWait();
        res.ifPresent(item -> {
            if (tipo.tieneFk() && item.getFkId() == null) {
                AlertUtil.warning("Dato requerido", "Debe seleccionar una " + tipo.labelFk + ".");
                return;
            }
            try {
                if (esNuevo) {
                    dao.insertar(tipo, item);
                } else {
                    dao.actualizar(tipo, item);
                }
                cargar();
            } catch (Exception ex) {
                AlertUtil.sqlError("guardar en " + tipo.titulo, ex);
            }
        });
    }
}
