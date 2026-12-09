package com.vetcare.view;

import com.vetcare.model.CatalogoItem;
import com.vetcare.util.IconFactory;
import javafx.geometry.Insets;
import javafx.geometry.Pos;
import javafx.scene.control.Button;
import javafx.scene.control.CheckBox;
import javafx.scene.control.ComboBox;
import javafx.scene.control.Label;
import javafx.scene.control.ScrollPane;
import javafx.scene.control.TextField;
import javafx.scene.layout.HBox;
import javafx.scene.layout.Priority;
import javafx.scene.layout.Region;
import javafx.scene.layout.VBox;

/**
 * Vista de mantenimiento de Razas / Tipos / Variedades organizada en secciones
 * colapsables independientes por especie (identidad verde y blanca Vet-Care).
 */
public class RazaView extends VBox {

    private final TextField txtBuscar = new TextField();
    private final ComboBox<CatalogoItem> cmbEspecieFiltro = new ComboBox<>();
    private final CheckBox chkInactivos = new CheckBox("Mostrar inactivas");
    private final Button btnNuevo;
    private final Button btnEditar;
    private final Button btnEliminar;
    private final Button btnRestaurar;
    private final Button btnExpandirTodo;
    private final Button btnContraerTodo;
    private final Button btnRefrescar;
    private final Label lblResumenSeleccion = new Label("Selecciona una raza o variedad dentro de cualquier especie para editar o desactivar.");
    private final VBox seccionesContainer = new VBox(12);

    public RazaView() {
        setSpacing(16);
        setPadding(new Insets(24, 28, 24, 28));
        getStyleClass().add("content-area");

        btnNuevo = UiComponents.iconButton("Nueva Raza / Variedad", IconFactory.PLUS, "#FFFFFF", "btn-primary");
        btnEditar = UiComponents.iconButton("Editar", IconFactory.EDIT, "#FFFFFF", "btn-info");
        btnEliminar = UiComponents.iconButton("Desactivar", IconFactory.TRASH, "#DC2626", "btn-danger");
        btnRestaurar = UiComponents.iconButton("Restaurar", IconFactory.RESTORE, "#15803D", "btn-success");
        btnExpandirTodo = UiComponents.iconButton("Expandir", IconFactory.CHEVRON_DOWN, "#1E293B", "btn-secondary");
        btnContraerTodo = UiComponents.iconButton("Contraer", IconFactory.CHEVRON_UP, "#1E293B", "btn-secondary");
        btnRefrescar = UiComponents.iconButton("Actualizar", IconFactory.REFRESH, "#1E293B", "btn-secondary");

        HBox header = UiComponents.pageHeader(
                "Razas, Tipos y Variedades",
                "Catálogo clasificado por especie en orden alfabético (secciones expandibles)",
                btnNuevo, btnRefrescar
        );

        txtBuscar.setPromptText("Buscar por nombre de raza o variedad...");
        txtBuscar.setPrefWidth(270);

        cmbEspecieFiltro.setPromptText("Todas las especies");
        cmbEspecieFiltro.setPrefWidth(200);

        Region spacer = new Region();
        HBox.setHgrow(spacer, Priority.ALWAYS);

        HBox toolbar = new HBox(8, txtBuscar, cmbEspecieFiltro, chkInactivos, btnExpandirTodo, btnContraerTodo,
                spacer, btnEditar, btnEliminar, btnRestaurar);
        toolbar.setAlignment(Pos.CENTER_LEFT);

        lblResumenSeleccion.setStyle("-fx-text-fill: #0F766E; -fx-font-size: 12px; -fx-font-weight: 600;");

        seccionesContainer.setPadding(new Insets(4, 4, 8, 4));
        ScrollPane scroll = new ScrollPane(seccionesContainer);
        scroll.setFitToWidth(true);
        scroll.setStyle("-fx-background-color: transparent; -fx-background: transparent; -fx-border-color: transparent;");
        VBox.setVgrow(scroll, Priority.ALWAYS);

        VBox card = new VBox(12, toolbar, lblResumenSeleccion, scroll);
        card.getStyleClass().add("card");
        VBox.setVgrow(card, Priority.ALWAYS);

        getChildren().addAll(header, card);
    }

    public TextField getTxtBuscar() {
        return txtBuscar;
    }

    public ComboBox<CatalogoItem> getCmbEspecieFiltro() {
        return cmbEspecieFiltro;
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

    public Button getBtnExpandirTodo() {
        return btnExpandirTodo;
    }

    public Button getBtnContraerTodo() {
        return btnContraerTodo;
    }

    public Button getBtnRefrescar() {
        return btnRefrescar;
    }

    public Label getLblResumenSeleccion() {
        return lblResumenSeleccion;
    }

    public VBox getSeccionesContainer() {
        return seccionesContainer;
    }
}
