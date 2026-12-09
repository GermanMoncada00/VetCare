package com.vetcare.controller;

import com.vetcare.dao.CatalogoDAO;
import com.vetcare.dao.CatalogoTipo;
import com.vetcare.model.CatalogoItem;
import com.vetcare.util.AlertUtil;
import com.vetcare.util.AppIconUtil;
import com.vetcare.view.RazaView;
import com.vetcare.view.UiComponents;
import javafx.beans.property.SimpleBooleanProperty;
import javafx.beans.property.SimpleIntegerProperty;
import javafx.beans.property.SimpleStringProperty;
import javafx.collections.FXCollections;
import javafx.geometry.Insets;
import javafx.scene.Node;
import javafx.scene.control.ButtonBar;
import javafx.scene.control.ButtonType;
import javafx.scene.control.ComboBox;
import javafx.scene.control.Dialog;
import javafx.scene.control.Label;
import javafx.scene.control.ListCell;
import javafx.scene.control.TableColumn;
import javafx.scene.control.TableView;
import javafx.scene.control.TextField;
import javafx.scene.control.TitledPane;
import javafx.scene.layout.VBox;

import java.text.Collator;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;

/**
 * Controlador MVC para el catálogo de Razas / Tipos / Variedades agrupado por
 * especie. Reutiliza {@link CatalogoDAO} sin duplicar acceso a datos.
 */
public class RazaController {

    private final RazaView view;
    private final CatalogoDAO dao = new CatalogoDAO();
    private final Collator esCollator = Collator.getInstance(Locale.forLanguageTag("es-HN"));

    private List<CatalogoItem> especiesActivas = new ArrayList<>();
    private List<CatalogoItem> todasLasRazas = new ArrayList<>();
    private final List<TableView<CatalogoItem>> tablasSecciones = new ArrayList<>();
    private CatalogoItem seleccionActual;

    public RazaController(RazaView view) {
        this.view = view;
        esCollator.setStrength(Collator.PRIMARY);

        configurarComboEspecie();
        bindEvents();
        cargar();
    }

    public static String etiquetaClasificacionParaEspecie(String nombreEspecie) {
        if (nombreEspecie == null) {
            return "Razas";
        }
        String lower = nombreEspecie.toLowerCase(Locale.ROOT);
        if (lower.contains("canino") || lower.contains("perro")
                || lower.contains("felino") || lower.contains("gato")
                || lower.contains("conejo")) {
            return "Razas";
        }
        return "Tipos / Variedades";
    }

    private void configurarComboEspecie() {
        view.getCmbEspecieFiltro().setCellFactory(lv -> new ListCell<>() {
            @Override
            protected void updateItem(CatalogoItem item, boolean empty) {
                super.updateItem(item, empty);
                setText(empty || item == null ? "Todas las especies" : item.getNombre());
            }
        });
        view.getCmbEspecieFiltro().setButtonCell(new ListCell<>() {
            @Override
            protected void updateItem(CatalogoItem item, boolean empty) {
                super.updateItem(item, empty);
                setText(empty || item == null ? "Todas las especies" : item.getNombre());
            }
        });
    }

    private void bindEvents() {
        view.getBtnRefrescar().setOnAction(e -> cargar());
        view.getChkInactivos().setOnAction(e -> cargar());
        view.getTxtBuscar().textProperty().addListener((o, ov, nv) -> renderizarSecciones());
        view.getCmbEspecieFiltro().setOnAction(e -> renderizarSecciones());

        view.getBtnExpandirTodo().setOnAction(e -> setExpansionTodas(true));
        view.getBtnContraerTodo().setOnAction(e -> setExpansionTodas(false));

        view.getBtnNuevo().setOnAction(e -> abrirFormulario(null));
        view.getBtnEditar().setOnAction(e -> {
            if (seleccionActual == null) {
                AlertUtil.warning("Selección requerida", "Selecciona una raza o variedad en alguna sección para editar.");
                return;
            }
            abrirFormulario(seleccionActual);
        });
        view.getBtnEliminar().setOnAction(e -> {
            if (seleccionActual == null) {
                AlertUtil.warning("Selección requerida", "Selecciona una raza o variedad para desactivar.");
                return;
            }
            if (AlertUtil.confirm("Eliminado Lógico", "¿Desactivar '" + seleccionActual.getNombre() + "'?")) {
                try {
                    dao.eliminar(CatalogoTipo.RAZA, seleccionActual.getId());
                    cargar();
                } catch (Exception ex) {
                    AlertUtil.sqlError("desactivar raza", ex);
                }
            }
        });
        view.getBtnRestaurar().setOnAction(e -> {
            if (seleccionActual == null) {
                AlertUtil.warning("Selección requerida", "Selecciona un registro inactivo para restaurar.");
                return;
            }
            try {
                dao.restaurar(CatalogoTipo.RAZA, seleccionActual.getId());
                cargar();
            } catch (Exception ex) {
                AlertUtil.sqlError("restaurar raza", ex);
            }
        });
    }

    public void cargar() {
        try {
            CatalogoItem especiePrevia = view.getCmbEspecieFiltro().getValue();
            especiesActivas = dao.listar(CatalogoTipo.ESPECIE, false);
            todasLasRazas = dao.listar(CatalogoTipo.RAZA, view.getChkInactivos().isSelected());

            view.getCmbEspecieFiltro().getItems().clear();
            view.getCmbEspecieFiltro().getItems().add(null);
            view.getCmbEspecieFiltro().getItems().addAll(especiesActivas);
            if (especiePrevia != null) {
                especiesActivas.stream()
                        .filter(sp -> sp.getId() == especiePrevia.getId())
                        .findFirst()
                        .ifPresent(view.getCmbEspecieFiltro()::setValue);
            }

            seleccionActual = null;
            view.getLblResumenSeleccion().setText(
                    "Total cargado: " + todasLasRazas.size() + " registros distribuidos en " + especiesActivas.size() + " especies."
            );
            renderizarSecciones();
        } catch (Exception ex) {
            AlertUtil.sqlError("cargar catálogo de razas", ex);
        }
    }

    private void renderizarSecciones() {
        view.getSeccionesContainer().getChildren().clear();
        tablasSecciones.clear();
        seleccionActual = null;

        String termino = view.getTxtBuscar().getText() == null ? "" : view.getTxtBuscar().getText().trim().toLowerCase(Locale.ROOT);
        CatalogoItem filtroEsp = view.getCmbEspecieFiltro().getValue();

        // Agrupar preservando el orden ascendente de especies
        Map<Integer, String> nombresEspecie = new LinkedHashMap<>();
        Map<Integer, List<CatalogoItem>> agrupadas = new LinkedHashMap<>();

        for (CatalogoItem esp : especiesActivas) {
            if (filtroEsp != null && esp.getId() != filtroEsp.getId()) {
                continue;
            }
            nombresEspecie.put(esp.getId(), esp.getNombre());
            agrupadas.put(esp.getId(), new ArrayList<>());
        }

        for (CatalogoItem raza : todasLasRazas) {
            if (raza.getFkId() == null) {
                continue;
            }
            if (filtroEsp != null && raza.getFkId() != filtroEsp.getId()) {
                continue;
            }
            if (!termino.isEmpty() && (raza.getNombre() == null || !raza.getNombre().toLowerCase(Locale.ROOT).contains(termino))) {
                continue;
            }
            nombresEspecie.putIfAbsent(raza.getFkId(), raza.getFkNombre() != null ? raza.getFkNombre() : "Especie #" + raza.getFkId());
            agrupadas.computeIfAbsent(raza.getFkId(), k -> new ArrayList<>()).add(raza);
        }

        Comparator<CatalogoItem> ordenAlfabetico = (a, b) -> esCollator.compare(
                a.getNombre() != null ? a.getNombre() : "",
                b.getNombre() != null ? b.getNombre() : ""
        );

        int seccionesMostradas = 0;
        for (Map.Entry<Integer, List<CatalogoItem>> entry : agrupadas.entrySet()) {
            List<CatalogoItem> lista = entry.getValue();
            if (!termino.isEmpty() && lista.isEmpty()) {
                continue;
            }
            lista.sort(ordenAlfabetico);

            String nombreEsp = nombresEspecie.get(entry.getKey());
            String tipoClasificacion = etiquetaClasificacionParaEspecie(nombreEsp);

            TableView<CatalogoItem> tbl = crearTablaSeccion(tipoClasificacion, lista);
            tablasSecciones.add(tbl);

            String titulo = nombreEsp + "  ·  " + tipoClasificacion + " (" + lista.size() + " registros)";
            TitledPane pane = new TitledPane(titulo, tbl);
            pane.getStyleClass().add("species-titled-pane");
            pane.setExpanded(filtroEsp != null || !termino.isEmpty() || seccionesMostradas < 2);
            view.getSeccionesContainer().getChildren().add(pane);
            seccionesMostradas++;
        }

        if (seccionesMostradas == 0) {
            Label vacio = new Label("No se encontraron razas o variedades que coincidan con el filtro aplicado.");
            vacio.setStyle("-fx-text-fill: #64748B; -fx-padding: 18;");
            view.getSeccionesContainer().getChildren().add(vacio);
        }
    }

    private TableView<CatalogoItem> crearTablaSeccion(String tipoClasificacion, List<CatalogoItem> items) {
        TableView<CatalogoItem> tbl = new TableView<>(FXCollections.observableArrayList(items));
        tbl.setColumnResizePolicy(TableView.CONSTRAINED_RESIZE_POLICY_FLEX_LAST_COLUMN);

        int filasVisibles = Math.max(2, Math.min(items.size(), 8));
        tbl.setPrefHeight(42 + filasVisibles * 38.0);

        TableColumn<CatalogoItem, Number> colId = new TableColumn<>("ID");
        colId.setCellValueFactory(d -> new SimpleIntegerProperty(d.getValue().getId()));
        colId.setMinWidth(55);
        colId.setMaxWidth(75);

        TableColumn<CatalogoItem, String> colNombre = new TableColumn<>(tipoClasificacion.equals("Razas") ? "Raza" : "Tipo / Variedad");
        colNombre.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombre()));

        TableColumn<CatalogoItem, Boolean> colEstado = new TableColumn<>("Estado");
        colEstado.setCellValueFactory(d -> new SimpleBooleanProperty(d.getValue().isActivo()));
        colEstado.setCellFactory(UiComponents.statusBadgeCellFactory());
        colEstado.setMaxWidth(115);

        tbl.getColumns().addAll(colId, colNombre, colEstado);

        tbl.getSelectionModel().selectedItemProperty().addListener((obs, oldVal, newVal) -> {
            if (newVal != null) {
                seleccionActual = newVal;
                // Limpiar selección en las demás tablas para evitar ambigüedad
                for (TableView<CatalogoItem> otra : tablasSecciones) {
                    if (otra != tbl) {
                        otra.getSelectionModel().clearSelection();
                    }
                }
                view.getLblResumenSeleccion().setText(
                        "Seleccionado: " + newVal.getNombre() + " (" + newVal.getFkNombre() + " · ID #" + newVal.getId() + ")"
                );
            }
        });

        return tbl;
    }

    private void setExpansionTodas(boolean expandir) {
        for (Node n : view.getSeccionesContainer().getChildren()) {
            if (n instanceof TitledPane tp) {
                tp.setExpanded(expandir);
            }
        }
    }

    private void abrirFormulario(CatalogoItem existente) {
        boolean esNuevo = (existente == null);
        if (especiesActivas.isEmpty()) {
            AlertUtil.warning("Sin especies", "Primero registra al menos una especie en Mantenimiento.");
            return;
        }

        Dialog<CatalogoItem> dialog = new Dialog<>();
        AppIconUtil.configurarDialogo(dialog);
        dialog.setTitle(esNuevo ? "Nueva Raza / Variedad" : "Editar Raza / Variedad");
        ButtonType btnGuardar = new ButtonType("Guardar", ButtonBar.ButtonData.OK_DONE);
        dialog.getDialogPane().getButtonTypes().addAll(btnGuardar, ButtonType.CANCEL);

        ComboBox<CatalogoItem> cmbEspecie = new ComboBox<>(FXCollections.observableArrayList(especiesActivas));
        cmbEspecie.setMaxWidth(Double.MAX_VALUE);

        if (!esNuevo && existente.getFkId() != null) {
            especiesActivas.stream().filter(sp -> sp.getId() == existente.getFkId()).findFirst().ifPresent(cmbEspecie::setValue);
        } else if (view.getCmbEspecieFiltro().getValue() != null) {
            cmbEspecie.setValue(view.getCmbEspecieFiltro().getValue());
        } else {
            cmbEspecie.getSelectionModel().selectFirst();
        }

        TextField txtNombre = new TextField(esNuevo ? "" : existente.getNombre());
        txtNombre.setPromptText("Ej. Golden Retriever, Sirio, Iguana verde, Otra o No aplica");

        Label lblTipoInfo = new Label();
        lblTipoInfo.setStyle("-fx-text-fill: #0F766E; -fx-font-size: 11.5px; -fx-font-weight: 600;");
        Runnable actualizarHint = () -> {
            CatalogoItem sp = cmbEspecie.getValue();
            if (sp != null) {
                String clas = etiquetaClasificacionParaEspecie(sp.getNombre());
                lblTipoInfo.setText("Clasificación para " + sp.getNombre() + ": " + clas);
            }
        };
        cmbEspecie.valueProperty().addListener((o, ov, nv) -> actualizarHint.run());
        actualizarHint.run();

        VBox content = new VBox(10,
                UiComponents.labeledField("Especie *", cmbEspecie),
                lblTipoInfo,
                UiComponents.labeledField("Nombre de raza / tipo / variedad *", txtNombre)
        );
        content.setPadding(new Insets(14));
        content.setPrefWidth(420);
        dialog.getDialogPane().setContent(content);

        dialog.setResultConverter(btn -> {
            if (btn == btnGuardar) {
                if (cmbEspecie.getValue() == null || txtNombre.getText().isBlank()) {
                    AlertUtil.warning("Datos requeridos", "Selecciona la especie e ingresa el nombre.");
                    return null;
                }
                CatalogoItem item = new CatalogoItem();
                if (!esNuevo) {
                    item.setId(existente.getId());
                }
                item.setNombre(txtNombre.getText().trim());
                item.setFkId(cmbEspecie.getValue().getId());
                return item;
            }
            return null;
        });

        Optional<CatalogoItem> res = dialog.showAndWait();
        res.ifPresent(item -> {
            try {
                if (esNuevo) {
                    dao.insertar(CatalogoTipo.RAZA, item);
                } else {
                    dao.actualizar(CatalogoTipo.RAZA, item);
                }
                cargar();
            } catch (Exception ex) {
                AlertUtil.sqlError("guardar raza o variedad", ex);
            }
        });
    }
}
