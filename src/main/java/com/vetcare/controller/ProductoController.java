package com.vetcare.controller;

import com.vetcare.config.AccessControl;
import com.vetcare.dao.CatalogoDAO;
import com.vetcare.dao.CatalogoTipo;
import com.vetcare.dao.ProductoDAO;
import com.vetcare.model.CatalogoItem;
import com.vetcare.model.Producto;
import com.vetcare.util.AlertUtil;
import com.vetcare.util.AppIconUtil;
import com.vetcare.util.IconFactory;
import com.vetcare.util.ProductImageManager;
import com.vetcare.view.ProductoView;
import com.vetcare.view.UiComponents;
import javafx.collections.FXCollections;
import javafx.collections.ObservableList;
import javafx.geometry.Insets;
import javafx.geometry.Pos;
import javafx.scene.control.Button;
import javafx.scene.control.ButtonBar;
import javafx.scene.control.ButtonType;
import javafx.scene.control.ComboBox;
import javafx.scene.control.Dialog;
import javafx.scene.control.Label;
import javafx.scene.control.TextArea;
import javafx.scene.control.TextField;
import javafx.scene.control.TextInputDialog;
import javafx.scene.image.ImageView;
import javafx.scene.layout.HBox;
import javafx.scene.layout.Priority;
import javafx.scene.layout.StackPane;
import javafx.scene.layout.VBox;
import javafx.scene.shape.Rectangle;
import javafx.stage.FileChooser;

import java.io.File;
import java.math.BigDecimal;
import java.util.List;
import java.util.concurrent.atomic.AtomicBoolean;
import java.util.concurrent.atomic.AtomicReference;

public class ProductoController {

    private final ProductoView view;
    private final ProductoDAO dao = new ProductoDAO();
    private final CatalogoDAO catalogoDAO = new CatalogoDAO();
    private final ObservableList<Producto> data = FXCollections.observableArrayList();

    public ProductoController(ProductoView view) {
        this.view = view;
        view.getTabla().setItems(data);

        boolean puedeGestionar = AccessControl.puedeGestionarInventario();
        if (!puedeGestionar) {
            view.aplicarModoSoloConsulta();
        }

        view.getBtnRefrescar().setOnAction(e -> cargar());
        view.getChkInactivos().setOnAction(e -> cargar());
        view.getTxtBuscar().textProperty().addListener((o, ov, nv) -> buscar());
        view.getBtnNuevo().setOnAction(e -> {
            if (!AccessControl.verificarPermisoConAlerta(AccessControl.puedeGestionarInventario(), "registrar productos en inventario")) {
                return;
            }
            abrirFormulario(null);
        });
        view.getBtnEditar().setOnAction(e -> {
            if (!AccessControl.verificarPermisoConAlerta(AccessControl.puedeGestionarInventario(), "editar productos del inventario")) {
                return;
            }
            Producto sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección", "Selecciona un producto.");
                return;
            }
            abrirFormulario(sel);
        });
        view.getBtnStock().setOnAction(e -> {
            if (!AccessControl.verificarPermisoConAlerta(AccessControl.puedeGestionarInventario(), "ajustar existencias del inventario")) {
                return;
            }
            Producto sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección", "Selecciona un producto para ajustar su stock.");
                return;
            }
            TextInputDialog dlg = new TextInputDialog("10");
            AppIconUtil.configurarDialogo(dlg);
            dlg.setTitle("Ajuste de Inventario");
            dlg.setHeaderText(sel.getNombreProducto() + " · Stock actual: " + sel.getCantidadActual());
            dlg.setContentText("Cantidad a sumar (positivo) o restar (negativo):");
            dlg.showAndWait().ifPresent(val -> {
                try {
                    dao.ajustarStock(sel.getIdProducto(), Integer.parseInt(val.trim()));
                    cargar();
                } catch (NumberFormatException nfe) {
                    AlertUtil.warning("Valor inválido", "Ingresa un número entero (ej. 10 o -3).");
                } catch (Exception ex) {
                    AlertUtil.sqlError("ajustar stock", ex);
                }
            });
        });
        view.getBtnEliminar().setOnAction(e -> {
            if (!AccessControl.verificarPermisoConAlerta(AccessControl.puedeGestionarInventario(), "desactivar productos del inventario")) {
                return;
            }
            Producto sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                return;
            }
            if (AlertUtil.confirm("Eliminado Lógico", "¿Desactivar el producto '" + sel.getNombreProducto() + "'?")) {
                try {
                    dao.eliminar(sel.getIdProducto());
                    cargar();
                } catch (Exception ex) {
                    AlertUtil.sqlError("desactivar producto", ex);
                }
            }
        });
        view.getBtnRestaurar().setOnAction(e -> {
            if (!AccessControl.verificarPermisoConAlerta(AccessControl.puedeGestionarInventario(), "restaurar productos del inventario")) {
                return;
            }
            Producto sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                return;
            }
            try {
                dao.restaurar(sel.getIdProducto());
                cargar();
            } catch (Exception ex) {
                AlertUtil.sqlError("restaurar producto", ex);
            }
        });

        cargar();
    }

    public void cargar() {
        try {
            boolean incluirInactivos = AccessControl.puedeGestionarInventario() && view.getChkInactivos().isSelected();
            data.setAll(dao.listar(incluirInactivos));
        } catch (Exception ex) {
            AlertUtil.sqlError("cargar productos", ex);
        }
    }

    private void buscar() {
        String t = view.getTxtBuscar().getText().trim();
        boolean incluirInactivos = AccessControl.puedeGestionarInventario() && view.getChkInactivos().isSelected();
        try {
            if (t.isEmpty()) {
                data.setAll(dao.listar(incluirInactivos));
            } else {
                data.setAll(dao.buscar(t, null, incluirInactivos));
            }
        } catch (Exception ex) {
            AlertUtil.sqlError("buscar productos", ex);
        }
    }

    private void abrirFormulario(Producto existente) {
        boolean esNuevo = (existente == null);
        try {
            List<CatalogoItem> categorias = catalogoDAO.listar(CatalogoTipo.CATEGORIA_PRODUCTO, false);
            List<CatalogoItem> proveedores = catalogoDAO.listar(CatalogoTipo.PROVEEDOR, false);
            if (categorias.isEmpty() || proveedores.isEmpty()) {
                AlertUtil.warning("Catálogos requeridos", "Primero registra al menos una Categoría de Producto y un Proveedor en Mantenimiento.");
                return;
            }

            Dialog<Producto> dialog = new Dialog<>();
            AppIconUtil.configurarDialogo(dialog);
            dialog.setTitle(esNuevo ? "Nuevo Producto" : "Editar Producto");
            ButtonType btnGuardar = new ButtonType("Guardar", ButtonBar.ButtonData.OK_DONE);
            dialog.getDialogPane().getButtonTypes().addAll(btnGuardar, ButtonType.CANCEL);

            TextField txtNom = new TextField(esNuevo ? "" : existente.getNombreProducto());
            TextField txtMedida = new TextField(esNuevo ? "Unidad" : existente.getTipoMedida());
            TextField txtPrecio = new TextField(esNuevo ? "" : existente.getPrecioVenta().toPlainString());
            TextField txtStock = new TextField(esNuevo ? "10" : String.valueOf(existente.getCantidadActual()));
            TextField txtMin = new TextField(esNuevo || existente.getStockMinimo() == null ? "5" : existente.getStockMinimo().toPlainString());
            TextField txtMax = new TextField(esNuevo || existente.getStockMaximo() == null ? "100" : existente.getStockMaximo().toPlainString());
            TextArea txtDesc = new TextArea(esNuevo || existente.getDescripcion() == null ? "" : existente.getDescripcion());
            txtDesc.setPrefRowCount(2);

            ComboBox<CatalogoItem> cmbCat = new ComboBox<>(FXCollections.observableArrayList(categorias));
            cmbCat.setMaxWidth(Double.MAX_VALUE);
            ComboBox<CatalogoItem> cmbProv = new ComboBox<>(FXCollections.observableArrayList(proveedores));
            cmbProv.setMaxWidth(Double.MAX_VALUE);

            if (esNuevo) {
                cmbCat.getSelectionModel().selectFirst();
                cmbProv.getSelectionModel().selectFirst();
            } else {
                categorias.stream().filter(c -> c.getId() == existente.getIdCategoria()).findFirst().ifPresent(cmbCat::setValue);
                proveedores.stream().filter(p -> p.getId() == existente.getIdProveedor()).findFirst().ifPresent(cmbProv::setValue);
            }

            // --- Gestión de imagen del producto (previsualización, seleccionar, cambiar, eliminar) ---
            String rutaOriginal = esNuevo ? null : existente.getRutaImagen();
            AtomicReference<File> archivoSeleccionado = new AtomicReference<>(null);
            AtomicBoolean imagenEliminada = new AtomicBoolean(false);

            ImageView previewView = new ImageView(ProductImageManager.cargarImagen(rutaOriginal, 200, 200));
            previewView.setFitWidth(104);
            previewView.setFitHeight(104);
            previewView.setPreserveRatio(true);
            previewView.setSmooth(true);
            Rectangle previewClip = new Rectangle(104, 104);
            previewClip.setArcWidth(12);
            previewClip.setArcHeight(12);
            previewView.setClip(previewClip);

            StackPane previewFrame = new StackPane(previewView);
            previewFrame.getStyleClass().add("product-image-preview-frame");

            Label lblEstadoImg = new Label(
                    ProductImageManager.tieneImagenPersonalizada(rutaOriginal)
                    ? "Imagen asignada: " + new File(rutaOriginal).getName()
                    : "Sin imagen asignada (se usará sin_imagen.png)"
            );
            lblEstadoImg.getStyleClass().add("product-image-meta");
            lblEstadoImg.setWrapText(true);

            Label lblHintImg = new Label("Formatos permitidos: JPG, JPEG y PNG. Se copiará al guardar.");
            lblHintImg.getStyleClass().add("product-image-hint");
            lblHintImg.setWrapText(true);

            Button btnSeleccionarImg = UiComponents.iconButton("Seleccionar imagen", IconFactory.IMAGE, "#FFFFFF", "btn-primary");
            Button btnQuitarImg = UiComponents.iconButton("Eliminar imagen", IconFactory.TRASH, "#DC2626", "btn-danger");
            btnQuitarImg.setDisable(!ProductImageManager.tieneImagenPersonalizada(rutaOriginal));

            btnSeleccionarImg.setOnAction(e -> {
                FileChooser chooser = new FileChooser();
                chooser.setTitle("Seleccionar imagen del producto");
                chooser.getExtensionFilters().add(
                        new FileChooser.ExtensionFilter("Imágenes (*.jpg, *.jpeg, *.png)", "*.jpg", "*.jpeg", "*.png", "*.JPG", "*.JPEG", "*.PNG")
                );
                File elegido = chooser.showOpenDialog(dialog.getDialogPane().getScene().getWindow());
                if (elegido != null) {
                    archivoSeleccionado.set(elegido);
                    imagenEliminada.set(false);
                    previewView.setImage(ProductImageManager.cargarPreviewArchivo(elegido, 200, 200));
                    lblEstadoImg.setText("Seleccionada: " + elegido.getName());
                    btnQuitarImg.setDisable(false);
                }
            });

            btnQuitarImg.setOnAction(e -> {
                archivoSeleccionado.set(null);
                imagenEliminada.set(true);
                previewView.setImage(ProductImageManager.cargarImagenPredeterminada(200, 200));
                lblEstadoImg.setText("Sin imagen asignada (se usará sin_imagen.png)");
                btnQuitarImg.setDisable(true);
            });

            HBox imgButtons = new HBox(8, btnSeleccionarImg, btnQuitarImg);
            VBox imgMetaCol = new VBox(6, lblEstadoImg, lblHintImg, imgButtons);
            imgMetaCol.setAlignment(Pos.CENTER_LEFT);
            HBox.setHgrow(imgMetaCol, Priority.ALWAYS);

            HBox imagePanel = new HBox(14, previewFrame, imgMetaCol);
            imagePanel.getStyleClass().add("product-image-panel");
            imagePanel.setAlignment(Pos.CENTER_LEFT);

            VBox content = new VBox(10,
                    UiComponents.labeledField("Imagen del producto", imagePanel),
                    UiComponents.labeledField("Nombre del producto *", txtNom),
                    new HBox(10, UiComponents.labeledField("Categoría *", cmbCat), UiComponents.labeledField("Proveedor *", cmbProv)),
                    new HBox(10, UiComponents.labeledField("Unidad / Medida *", txtMedida), UiComponents.labeledField("Precio Venta (L.) *", txtPrecio)),
                    new HBox(10, UiComponents.labeledField("Stock Actual *", txtStock), UiComponents.labeledField("Stock Mínimo *", txtMin), UiComponents.labeledField("Stock Máximo *", txtMax)),
                    UiComponents.labeledField("Descripción", txtDesc)
            );
            content.setPadding(new Insets(14));
            content.setPrefWidth(540);
            dialog.getDialogPane().setContent(content);

            dialog.setResultConverter(btn -> {
                if (btn == btnGuardar) {
                    if (cmbCat.getValue() == null || cmbProv.getValue() == null) {
                        AlertUtil.warning("Campos requeridos", "Selecciona una categoría y un proveedor activos.");
                        return null;
                    }
                    try {
                        Producto p = new Producto();
                        if (!esNuevo) {
                            p.setIdProducto(existente.getIdProducto());
                        }
                        p.setNombreProducto(txtNom.getText().trim());
                        p.setTipoMedida(txtMedida.getText().trim());
                        p.setPrecioVenta(new BigDecimal(txtPrecio.getText().trim()));
                        p.setCantidadActual(Integer.parseInt(txtStock.getText().trim()));
                        p.setStockMinimo(new BigDecimal(txtMin.getText().trim()));
                        p.setStockMaximo(new BigDecimal(txtMax.getText().trim()));
                        p.setDescripcion(txtDesc.getText().trim());
                        p.setIdCategoria(cmbCat.getValue().getId());
                        p.setIdProveedor(cmbProv.getValue().getId());
                        return p;
                    } catch (NumberFormatException nfe) {
                        AlertUtil.warning("Formato numérico", "Verifica precio y valores de stock.");
                        return null;
                    }
                }
                return null;
            });

            dialog.showAndWait().ifPresent(p -> {
                String nuevaRutaCopiada = null;
                try {
                    if (archivoSeleccionado.get() != null) {
                        nuevaRutaCopiada = ProductImageManager.guardarImagenProducto(archivoSeleccionado.get());
                        p.setRutaImagen(nuevaRutaCopiada);
                    } else if (imagenEliminada.get()) {
                        p.setRutaImagen(null);
                    } else {
                        p.setRutaImagen(rutaOriginal);
                    }

                    if (esNuevo) {
                        dao.insertar(p);
                    } else {
                        dao.actualizar(p);
                    }

                    // Limpiar la imagen anterior del disco solo si fue reemplazada o eliminada tras guardar en BD
                    if ((nuevaRutaCopiada != null || imagenEliminada.get())
                            && ProductImageManager.tieneImagenPersonalizada(rutaOriginal)) {
                        ProductImageManager.eliminarImagenAnterior(rutaOriginal);
                    }

                    cargar();
                } catch (Exception ex) {
                    // Revertir el archivo copiado si falló el guardado en MySQL
                    if (nuevaRutaCopiada != null) {
                        ProductImageManager.eliminarImagenAnterior(nuevaRutaCopiada);
                    }
                    AlertUtil.sqlError("guardar producto", ex);
                }
            });
        } catch (Exception ex) {
            AlertUtil.sqlError("abrir formulario de producto", ex);
        }
    }
}
