package com.vetcare.view;

import com.vetcare.dao.CatalogoTipo;
import com.vetcare.model.CatalogoItem;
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

/**
 * Vista genérica Material Design para poblar cualquiera de los 16 catálogos de
 * Mantenimiento.
 */
public class CatalogoView extends VBox {

    private final CatalogoTipo tipo;
    private final TextField txtBuscar = new TextField();
    private final CheckBox chkInactivos = new CheckBox("Mostrar inactivos");
    private final Button btnNuevo;
    private final Button btnEditar;
    private final Button btnEliminar;
    private final Button btnRestaurar;
    private final Button btnRefrescar;
    private final TableView<CatalogoItem> tabla = new TableView<>();

    public CatalogoView(CatalogoTipo tipo) {
        this.tipo = tipo;
        setSpacing(16);
        setPadding(new Insets(24, 28, 24, 28));
        getStyleClass().add("content-area");

        btnNuevo = UiComponents.iconButton("Nuevo", IconFactory.PLUS, "#FFFFFF", "btn-primary");
        btnEditar = UiComponents.iconButton("Editar", IconFactory.EDIT, "#FFFFFF", "btn-info");
        btnEliminar = UiComponents.iconButton("Desactivar", IconFactory.TRASH, "#DC2626", "btn-danger");
        btnRestaurar = UiComponents.iconButton("Restaurar", IconFactory.RESTORE, "#15803D", "btn-success");
        btnRefrescar = UiComponents.iconButton("Actualizar", IconFactory.REFRESH, "#1E293B", "btn-secondary");

        HBox header = UiComponents.pageHeader(tipo.titulo, tipo.subtitulo, btnNuevo, btnRefrescar);

        txtBuscar.setPromptText("Filtrar por nombre...");
        txtBuscar.setPrefWidth(260);

        Region spacer = new Region();
        HBox.setHgrow(spacer, Priority.ALWAYS);

        HBox toolbar = new HBox(10, txtBuscar, chkInactivos, spacer, btnEditar, btnEliminar, btnRestaurar);
        toolbar.setAlignment(Pos.CENTER_LEFT);

        configurarTabla();

        VBox card = new VBox(14, toolbar, tabla);
        card.getStyleClass().add("card");
        VBox.setVgrow(card, Priority.ALWAYS);
        VBox.setVgrow(tabla, Priority.ALWAYS);

        getChildren().addAll(header, card);
    }

    private void configurarTabla() {
        tabla.setColumnResizePolicy(TableView.CONSTRAINED_RESIZE_POLICY_FLEX_LAST_COLUMN);

        TableColumn<CatalogoItem, Number> colId = new TableColumn<>("ID");
        colId.setCellValueFactory(d -> new SimpleIntegerProperty(d.getValue().getId()));
        colId.setMaxWidth(80);
        colId.setMinWidth(60);

        TableColumn<CatalogoItem, String> colNombre = new TableColumn<>(tipo.labelNombre);
        colNombre.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombre()));
        tabla.getColumns().addAll(colId, colNombre);

        if (tipo.tieneFk()) {
            TableColumn<CatalogoItem, String> colFk = new TableColumn<>(tipo.labelFk);
            colFk.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getFkNombre()));
            tabla.getColumns().add(colFk);
        }

        if (tipo.tieneDescripcion()) {
            TableColumn<CatalogoItem, String> colDesc = new TableColumn<>(tipo.labelDescripcion);
            colDesc.setCellValueFactory(d -> new SimpleStringProperty(
                    d.getValue().getDescripcion() != null ? d.getValue().getDescripcion() : ""));
            tabla.getColumns().add(colDesc);
        }

        if (tipo.tieneBloqueaHorario) {
            TableColumn<CatalogoItem, String> colBloq = new TableColumn<>("Bloquea Horario");
            colBloq.setCellValueFactory(d -> new SimpleStringProperty(
                    Boolean.TRUE.equals(d.getValue().getFlagExtra()) ? "Sí" : "No"));
            colBloq.setMaxWidth(140);
            tabla.getColumns().add(colBloq);
        }

        TableColumn<CatalogoItem, Boolean> colEstado = new TableColumn<>("Estado");
        colEstado.setCellValueFactory(d -> new SimpleBooleanProperty(d.getValue().isActivo()));
        colEstado.setCellFactory(UiComponents.statusBadgeCellFactory());
        colEstado.setMaxWidth(120);
        tabla.getColumns().add(colEstado);
    }

    public CatalogoTipo getTipo() {
        return tipo;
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

    public Button getBtnEliminar() {
        return btnEliminar;
    }

    public Button getBtnRestaurar() {
        return btnRestaurar;
    }

    public Button getBtnRefrescar() {
        return btnRefrescar;
    }

    public TableView<CatalogoItem> getTabla() {
        return tabla;
    }
}
