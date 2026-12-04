package com.vetcare.controller;

import com.vetcare.dao.CatalogoDAO;
import com.vetcare.dao.CatalogoTipo;
import com.vetcare.dao.ProductoDAO;
import com.vetcare.model.CatalogoItem;
import com.vetcare.model.Producto;
import com.vetcare.util.AlertUtil;
import com.vetcare.view.ProductoView;
import com.vetcare.view.UiComponents;
import javafx.collections.FXCollections;
import javafx.collections.ObservableList;
import javafx.geometry.Insets;
import javafx.scene.control.ButtonBar;
import javafx.scene.control.ButtonType;
import javafx.scene.control.ComboBox;
import javafx.scene.control.Dialog;
import javafx.scene.control.TextArea;
import javafx.scene.control.TextField;
import javafx.scene.control.TextInputDialog;
import javafx.scene.layout.HBox;
import javafx.scene.layout.VBox;

import java.math.BigDecimal;
import java.util.List;

public class ProductoController {

    private final ProductoView view;
    private final ProductoDAO dao = new ProductoDAO();
    private final CatalogoDAO catalogoDAO = new CatalogoDAO();
    private final ObservableList<Producto> data = FXCollections.observableArrayList();

    public ProductoController(ProductoView view) {
        this.view = view;
        view.getTabla().setItems(data);

        view.getBtnRefrescar().setOnAction(e -> cargar());
        view.getChkInactivos().setOnAction(e -> cargar());
        view.getTxtBuscar().textProperty().addListener((o, ov, nv) -> buscar());
        view.getBtnNuevo().setOnAction(e -> abrirFormulario(null));
        view.getBtnEditar().setOnAction(e -> {
            Producto sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) { AlertUtil.warning("Selección", "Selecciona un producto."); return; }
            abrirFormulario(sel);
        });
        view.getBtnStock().setOnAction(e -> {
            Producto sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) { AlertUtil.warning("Selección", "Selecciona un producto para ajustar su stock."); return; }
            TextInputDialog dlg = new TextInputDialog("10");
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
            Producto sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) return;
            if (AlertUtil.confirm("Eliminado Lógico", "¿Desactivar el producto '" + sel.getNombreProducto() + "'?")) {
                try { dao.eliminar(sel.getIdProducto()); cargar(); } catch (Exception ex) { AlertUtil.sqlError("desactivar producto", ex); }
            }
        });
        view.getBtnRestaurar().setOnAction(e -> {
            Producto sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) return;
            try { dao.restaurar(sel.getIdProducto()); cargar(); } catch (Exception ex) { AlertUtil.sqlError("restaurar producto", ex); }
        });

        cargar();
    }

    public void cargar() {
        try { data.setAll(dao.listar(view.getChkInactivos().isSelected())); }
        catch (Exception ex) { AlertUtil.sqlError("cargar productos", ex); }
    }

    private void buscar() {
        String t = view.getTxtBuscar().getText().trim();
        try {
            if (t.isEmpty()) data.setAll(dao.listar(view.getChkInactivos().isSelected()));
            else data.setAll(dao.buscar(t, null, view.getChkInactivos().isSelected()));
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

            VBox content = new VBox(10,
                    UiComponents.labeledField("Nombre del producto *", txtNom),
                    new HBox(10, UiComponents.labeledField("Categoría *", cmbCat), UiComponents.labeledField("Proveedor *", cmbProv)),
                    new HBox(10, UiComponents.labeledField("Unidad / Medida *", txtMedida), UiComponents.labeledField("Precio Venta (L.) *", txtPrecio)),
                    new HBox(10, UiComponents.labeledField("Stock Actual *", txtStock), UiComponents.labeledField("Stock Mínimo *", txtMin), UiComponents.labeledField("Stock Máximo *", txtMax)),
                    UiComponents.labeledField("Descripción", txtDesc)
            );
            content.setPadding(new Insets(14));
            content.setPrefWidth(500);
            dialog.getDialogPane().setContent(content);

            dialog.setResultConverter(btn -> {
                if (btn == btnGuardar) {
                    try {
                        Producto p = esNuevo ? new Producto() : existente;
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
                try {
                    if (esNuevo) dao.insertar(p);
                    else dao.actualizar(p);
                    cargar();
                } catch (Exception ex) {
                    AlertUtil.sqlError("guardar producto", ex);
                }
            });
        } catch (Exception ex) {
            AlertUtil.sqlError("abrir formulario de producto", ex);
        }
    }
}
