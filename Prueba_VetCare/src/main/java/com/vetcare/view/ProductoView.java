package com.vetcare.view;

import com.vetcare.model.Producto;
import com.vetcare.util.IconFactory;
import com.vetcare.util.ProductImageManager;
import javafx.beans.property.SimpleBooleanProperty;
import javafx.beans.property.SimpleIntegerProperty;
import javafx.beans.property.SimpleObjectProperty;
import javafx.beans.property.SimpleStringProperty;
import javafx.geometry.Insets;
import javafx.geometry.Pos;
import javafx.scene.control.Button;
import javafx.scene.control.CheckBox;
import javafx.scene.control.Label;
import javafx.scene.control.TableCell;
import javafx.scene.control.TableColumn;
import javafx.scene.control.TableView;
import javafx.scene.control.TextField;
import javafx.scene.image.ImageView;
import javafx.scene.layout.HBox;
import javafx.scene.layout.Priority;
import javafx.scene.layout.Region;
import javafx.scene.layout.StackPane;
import javafx.scene.layout.VBox;
import javafx.scene.shape.Rectangle;

public class ProductoView extends VBox {

    private final TextField txtBuscar = new TextField();
    private final CheckBox chkInactivos = new CheckBox("Mostrar inactivos");
    private final Button btnNuevo;
    private final Button btnEditar;
    private final Button btnStock;
    private final Button btnEliminar;
    private final Button btnRestaurar;
    private final Button btnRefrescar;
    private final TableView<Producto> tabla = new TableView<>();
    private TableColumn<Producto, String> colProveedor;

    public ProductoView() {
        setSpacing(16);
        setPadding(new Insets(24, 28, 24, 28));
        getStyleClass().add("content-area");

        btnNuevo = UiComponents.iconButton("Nuevo Producto", IconFactory.PLUS, "#FFFFFF", "btn-primary");
        btnStock = UiComponents.iconButton("Ajustar Stock", IconFactory.INVENTORY, "#FFFFFF", "btn-info");
        btnEditar = UiComponents.iconButton("Editar", IconFactory.EDIT, "#1E293B", "btn-secondary");
        btnEliminar = UiComponents.iconButton("Desactivar", IconFactory.TRASH, "#DC2626", "btn-danger");
        btnRestaurar = UiComponents.iconButton("Restaurar", IconFactory.RESTORE, "#15803D", "btn-success");
        btnRefrescar = UiComponents.iconButton("Actualizar", IconFactory.REFRESH, "#1E293B", "btn-secondary");

        HBox header = UiComponents.pageHeader("Productos e Inventario", "Control de productos veterinarios, precios y existencias en almacén", btnNuevo, btnRefrescar);

        txtBuscar.setPromptText("Buscar por producto, categoría o proveedor...");
        txtBuscar.setPrefWidth(300);
        Region spacer = new Region();
        HBox.setHgrow(spacer, Priority.ALWAYS);
        HBox toolbar = new HBox(8, txtBuscar, chkInactivos, spacer, btnStock, btnEditar, btnEliminar, btnRestaurar);
        toolbar.setAlignment(Pos.CENTER_LEFT);

        tabla.getStyleClass().add("product-table");
        tabla.setColumnResizePolicy(TableView.CONSTRAINED_RESIZE_POLICY_FLEX_LAST_COLUMN);

        TableColumn<Producto, Number> colId = new TableColumn<>("ID");
        colId.setCellValueFactory(d -> new SimpleIntegerProperty(d.getValue().getIdProducto()));
        colId.setMaxWidth(55);

        TableColumn<Producto, String> colImg = new TableColumn<>("Imagen");
        colImg.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getRutaImagen()));
        colImg.setSortable(false);
        colImg.setMinWidth(68);
        colImg.setMaxWidth(74);
        colImg.setCellFactory(col -> new TableCell<>() {
            private final ImageView imageView = new ImageView();
            private final StackPane frame = new StackPane(imageView);

            {
                imageView.setFitWidth(40);
                imageView.setFitHeight(40);
                imageView.setPreserveRatio(true);
                imageView.setSmooth(true);
                Rectangle clip = new Rectangle(40, 40);
                clip.setArcWidth(8);
                clip.setArcHeight(8);
                imageView.setClip(clip);
                frame.getStyleClass().add("product-thumb-frame");
                setAlignment(Pos.CENTER);
            }

            @Override
            protected void updateItem(String rutaImagen, boolean empty) {
                super.updateItem(rutaImagen, empty);
                if (empty) {
                    setGraphic(null);
                } else {
                    imageView.setImage(ProductImageManager.cargarImagen(rutaImagen, 80, 80));
                    setGraphic(frame);
                }
            }
        });

        TableColumn<Producto, String> colNom = new TableColumn<>("Producto");
        colNom.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombreProducto()));

        TableColumn<Producto, String> colCat = new TableColumn<>("Categoría");
        colCat.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombreCategoria()));

        colProveedor = new TableColumn<>("Proveedor");
        colProveedor.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getNombreProveedor()));

        TableColumn<Producto, String> colPrecio = new TableColumn<>("Precio");
        colPrecio.setCellValueFactory(d -> new SimpleStringProperty("L. " + d.getValue().getPrecioVenta() + " / " + d.getValue().getTipoMedida()));
        colPrecio.setMaxWidth(150);

        TableColumn<Producto, Producto> colStock = new TableColumn<>("Stock");
        colStock.setCellValueFactory(d -> new SimpleObjectProperty<>(d.getValue()));
        colStock.setCellFactory(col -> new TableCell<>() {
            @Override
            protected void updateItem(Producto p, boolean empty) {
                super.updateItem(p, empty);
                if (empty || p == null) {
                    setGraphic(null);
                } else {
                    boolean bajo = p.getStockMinimo() != null && p.getCantidadActual() <= p.getStockMinimo().intValue();
                    Label pill = new Label(p.getCantidadActual() + (bajo ? " (Bajo)" : " uds"));
                    pill.getStyleClass().add(bajo ? "pill-warning" : "pill-active");
                    setGraphic(pill);
                }
            }
        });
        colStock.setMaxWidth(120);

        TableColumn<Producto, Boolean> colEst = new TableColumn<>("Estado");
        colEst.setCellValueFactory(d -> new SimpleBooleanProperty(d.getValue().isEstado()));
        colEst.setCellFactory(UiComponents.statusBadgeCellFactory());
        colEst.setMaxWidth(100);

        tabla.getColumns().addAll(colId, colImg, colNom, colCat, colProveedor, colPrecio, colStock, colEst);

        VBox card = new VBox(14, toolbar, tabla);
        card.getStyleClass().add("card");
        VBox.setVgrow(card, Priority.ALWAYS);
        VBox.setVgrow(tabla, Priority.ALWAYS);
        getChildren().addAll(header, card);
    }

    public void aplicarModoSoloConsulta() {
        btnNuevo.setVisible(false);
        btnNuevo.setManaged(false);
        btnStock.setVisible(false);
        btnStock.setManaged(false);
        btnEditar.setVisible(false);
        btnEditar.setManaged(false);
        btnEliminar.setVisible(false);
        btnEliminar.setManaged(false);
        btnRestaurar.setVisible(false);
        btnRestaurar.setManaged(false);
        chkInactivos.setVisible(false);
        chkInactivos.setManaged(false);
        if (colProveedor != null) {
            colProveedor.setVisible(false);
        }
        txtBuscar.setPromptText("Consultar por nombre o categoría...");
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

    public Button getBtnStock() {
        return btnStock;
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

    public TableView<Producto> getTabla() {
        return tabla;
    }
}
