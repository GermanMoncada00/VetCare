package com.vetcare.controller;

import com.vetcare.dao.MedicamentoDAO;
import com.vetcare.model.Medicamento;
import com.vetcare.util.AlertUtil;
import com.vetcare.view.MedicamentoView;
import com.vetcare.view.UiComponents;
import javafx.collections.FXCollections;
import javafx.collections.ObservableList;
import javafx.collections.transformation.FilteredList;
import javafx.geometry.Insets;
import javafx.scene.control.ButtonBar;
import javafx.scene.control.ButtonType;
import javafx.scene.control.DatePicker;
import javafx.scene.control.Dialog;
import javafx.scene.control.TextArea;
import javafx.scene.control.TextField;
import javafx.scene.layout.HBox;
import javafx.scene.layout.VBox;

import java.time.LocalDate;

public class MedicamentoController {

    private final MedicamentoView view;
    private final MedicamentoDAO dao = new MedicamentoDAO();
    private final ObservableList<Medicamento> master = FXCollections.observableArrayList();
    private final FilteredList<Medicamento> filtered;

    public MedicamentoController(MedicamentoView view) {
        this.view = view;
        this.filtered = new FilteredList<>(master, m -> true);
        view.getTabla().setItems(filtered);

        view.getBtnRefrescar().setOnAction(e -> cargar());
        view.getChkInactivos().setOnAction(e -> cargar());
        view.getTxtBuscar().textProperty().addListener((o, ov, nv) -> {
            String t = nv == null ? "" : nv.trim().toLowerCase();
            filtered.setPredicate(m -> t.isEmpty()
                    || m.getNombreMedicamento().toLowerCase().contains(t)
                    || (m.getPresentacion() != null && m.getPresentacion().toLowerCase().contains(t)));
        });
        view.getBtnNuevo().setOnAction(e -> abrirFormulario(null));
        view.getBtnEditar().setOnAction(e -> {
            Medicamento sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) { AlertUtil.warning("Selección", "Selecciona un medicamento."); return; }
            abrirFormulario(sel);
        });
        view.getBtnEliminar().setOnAction(e -> {
            Medicamento sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) return;
            if (AlertUtil.confirm("Eliminado Lógico", "¿Desactivar el medicamento '" + sel.getNombreMedicamento() + "'?")) {
                try { dao.eliminar(sel.getIdMedicamento()); cargar(); } catch (Exception ex) { AlertUtil.sqlError("desactivar medicamento", ex); }
            }
        });
        view.getBtnRestaurar().setOnAction(e -> {
            Medicamento sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) return;
            try { dao.restaurar(sel.getIdMedicamento()); cargar(); } catch (Exception ex) { AlertUtil.sqlError("restaurar medicamento", ex); }
        });

        cargar();
    }

    public void cargar() {
        try {
            master.setAll(dao.listar(view.getChkInactivos().isSelected()));
        } catch (Exception ex) {
            AlertUtil.sqlError("cargar medicamentos", ex);
        }
    }

    private void abrirFormulario(Medicamento existente) {
        boolean esNuevo = (existente == null);
        Dialog<Medicamento> dialog = new Dialog<>();
        dialog.setTitle(esNuevo ? "Nuevo Medicamento" : "Editar Medicamento");
        ButtonType btnGuardar = new ButtonType("Guardar", ButtonBar.ButtonData.OK_DONE);
        dialog.getDialogPane().getButtonTypes().addAll(btnGuardar, ButtonType.CANCEL);

        TextField txtNombre = new TextField(esNuevo ? "" : existente.getNombreMedicamento());
        TextField txtPres = new TextField(esNuevo || existente.getPresentacion() == null ? "" : existente.getPresentacion());
        TextArea txtDesc = new TextArea(esNuevo || existente.getDescripcion() == null ? "" : existente.getDescripcion());
        txtDesc.setPrefRowCount(2);
        DatePicker dpFab = new DatePicker(esNuevo ? LocalDate.now().minusMonths(1) : existente.getFechaFabricacion());
        DatePicker dpVen = new DatePicker(esNuevo ? LocalDate.now().plusYears(1) : existente.getFechaVencimiento());

        VBox content = new VBox(10,
                UiComponents.labeledField("Nombre *", txtNombre),
                UiComponents.labeledField("Presentación", txtPres),
                new HBox(10, UiComponents.labeledField("Fabricación *", dpFab), UiComponents.labeledField("Vencimiento *", dpVen)),
                UiComponents.labeledField("Descripción", txtDesc)
        );
        content.setPadding(new Insets(14));
        content.setPrefWidth(420);
        dialog.getDialogPane().setContent(content);

        dialog.setResultConverter(btn -> {
            if (btn == btnGuardar) {
                Medicamento m = esNuevo ? new Medicamento() : existente;
                m.setNombreMedicamento(txtNombre.getText().trim());
                m.setPresentacion(txtPres.getText().trim());
                m.setDescripcion(txtDesc.getText().trim());
                m.setFechaFabricacion(dpFab.getValue());
                m.setFechaVencimiento(dpVen.getValue());
                return m;
            }
            return null;
        });

        dialog.showAndWait().ifPresent(m -> {
            try {
                if (esNuevo) dao.insertar(m);
                else dao.actualizar(m);
                cargar();
            } catch (Exception ex) {
                AlertUtil.sqlError("guardar medicamento", ex);
            }
        });
    }
}
