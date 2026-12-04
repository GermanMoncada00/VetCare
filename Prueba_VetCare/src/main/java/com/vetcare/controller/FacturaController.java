package com.vetcare.controller;

import com.vetcare.dao.CatalogoDAO;
import com.vetcare.dao.CatalogoTipo;
import com.vetcare.dao.ClienteDAO;
import com.vetcare.dao.ConsultaDAO;
import com.vetcare.dao.FacturaDAO;
import com.vetcare.dao.ProductoDAO;
import com.vetcare.dao.ServicioDAO;
import com.vetcare.model.CatalogoItem;
import com.vetcare.model.Cliente;
import com.vetcare.model.Consulta;
import com.vetcare.model.DetalleFactura;
import com.vetcare.model.Factura;
import com.vetcare.model.Producto;
import com.vetcare.model.Servicio;
import com.vetcare.util.AlertUtil;
import com.vetcare.view.FacturaView;
import com.vetcare.view.UiComponents;
import javafx.beans.property.SimpleStringProperty;
import javafx.collections.FXCollections;
import javafx.collections.ObservableList;
import javafx.collections.transformation.FilteredList;
import javafx.geometry.Insets;
import javafx.scene.control.Button;
import javafx.scene.control.ButtonBar;
import javafx.scene.control.ButtonType;
import javafx.scene.control.ComboBox;
import javafx.scene.control.Dialog;
import javafx.scene.control.RadioButton;
import javafx.scene.control.TableColumn;
import javafx.scene.control.TableView;
import javafx.scene.control.TextField;
import javafx.scene.control.ToggleGroup;
import javafx.scene.layout.HBox;
import javafx.scene.layout.VBox;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.List;

public class FacturaController {

    private final FacturaView view;
    private final FacturaDAO dao = new FacturaDAO();
    private final ClienteDAO clienteDAO = new ClienteDAO();
    private final ConsultaDAO consultaDAO = new ConsultaDAO();
    private final CatalogoDAO catalogoDAO = new CatalogoDAO();
    private final ServicioDAO servicioDAO = new ServicioDAO();
    private final ProductoDAO productoDAO = new ProductoDAO();
    private final ObservableList<Factura> master = FXCollections.observableArrayList();
    private final FilteredList<Factura> filtered;

    public FacturaController(FacturaView view) {
        this.view = view;
        this.filtered = new FilteredList<>(master, f -> true);
        view.getTabla().setItems(filtered);

        view.getBtnRefrescar().setOnAction(e -> cargar());
        view.getChkInactivos().setOnAction(e -> cargar());
        view.getTxtBuscar().textProperty().addListener((o, ov, nv) -> {
            String t = nv == null ? "" : nv.trim().toLowerCase();
            filtered.setPredicate(f -> t.isEmpty()
                    || f.getNombreCliente().toLowerCase().contains(t)
                    || f.getMetodoPago().toLowerCase().contains(t)
                    || f.getEstadoFactura().toLowerCase().contains(t));
        });

        view.getBtnNuevo().setOnAction(e -> abrirFormulario(null));
        view.getBtnEditar().setOnAction(e -> {
            Factura sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) { AlertUtil.warning("Selección", "Selecciona una factura."); return; }
            abrirFormulario(sel);
        });
        view.getBtnDetalles().setOnAction(e -> {
            Factura sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) { AlertUtil.warning("Selección", "Selecciona una factura para gestionar sus ítems."); return; }
            abrirDetalles(sel);
        });
        view.getBtnEliminar().setOnAction(e -> {
            Factura sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) return;
            if (AlertUtil.confirm("Eliminado Lógico", "¿Desactivar la factura #" + sel.getIdFactura() + "?")) {
                try { dao.eliminar(sel.getIdFactura()); cargar(); } catch (Exception ex) { AlertUtil.sqlError("desactivar factura", ex); }
            }
        });
        view.getBtnRestaurar().setOnAction(e -> {
            Factura sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) return;
            try { dao.restaurar(sel.getIdFactura()); cargar(); } catch (Exception ex) { AlertUtil.sqlError("restaurar factura", ex); }
        });

        cargar();
    }

    public void cargar() {
        try { master.setAll(dao.listar(view.getChkInactivos().isSelected())); }
        catch (Exception ex) { AlertUtil.sqlError("cargar facturas", ex); }
    }

    private void abrirFormulario(Factura existente) {
        boolean esNuevo = (existente == null);
        try {
            List<Cliente> clientes = clienteDAO.listar(false);
            List<CatalogoItem> estados = catalogoDAO.listar(CatalogoTipo.ESTADO_FACTURA, false);
            List<CatalogoItem> metodos = catalogoDAO.listar(CatalogoTipo.METODO_PAGO, false);
            List<Consulta> consultas = consultaDAO.listar(false);

            if (clientes.isEmpty() || estados.isEmpty() || metodos.isEmpty()) {
                AlertUtil.warning("Catálogos requeridos", "Asegúrate de tener clientes, estados de factura y métodos de pago activos.");
                return;
            }

            Dialog<Factura> dialog = new Dialog<>();
            dialog.setTitle(esNuevo ? "Nueva Factura" : "Editar Factura #" + existente.getIdFactura());
            ButtonType btnGuardar = new ButtonType("Guardar", ButtonBar.ButtonData.OK_DONE);
            dialog.getDialogPane().getButtonTypes().addAll(btnGuardar, ButtonType.CANCEL);

            ComboBox<Cliente> cmbCli = new ComboBox<>(FXCollections.observableArrayList(clientes));
            cmbCli.setMaxWidth(Double.MAX_VALUE);
            cmbCli.setDisable(!esNuevo);

            ComboBox<CatalogoItem> cmbEst = new ComboBox<>(FXCollections.observableArrayList(estados));
            cmbEst.setMaxWidth(Double.MAX_VALUE);
            ComboBox<CatalogoItem> cmbMet = new ComboBox<>(FXCollections.observableArrayList(metodos));
            cmbMet.setMaxWidth(Double.MAX_VALUE);

            ComboBox<Consulta> cmbCons = new ComboBox<>();
            cmbCons.getItems().add(null);
            cmbCons.getItems().addAll(consultas);
            cmbCons.setMaxWidth(Double.MAX_VALUE);
            cmbCons.setPromptText("Opcional: asociar consulta");

            if (esNuevo) {
                cmbCli.getSelectionModel().selectFirst();
                cmbEst.getSelectionModel().selectFirst();
                cmbMet.getSelectionModel().selectFirst();
            } else {
                clientes.stream().filter(c -> c.getNumIdentidad().equals(existente.getIdCliente())).findFirst().ifPresent(cmbCli::setValue);
                estados.stream().filter(es -> es.getId() == existente.getIdEstadoFactura()).findFirst().ifPresent(cmbEst::setValue);
                metodos.stream().filter(m -> m.getId() == existente.getIdMetodoPago()).findFirst().ifPresent(cmbMet::setValue);
                if (existente.getIdConsulta() != null) {
                    consultas.stream().filter(c -> c.getIdConsulta() == existente.getIdConsulta()).findFirst().ifPresent(cmbCons::setValue);
                }
            }

            VBox content = new VBox(10,
                    UiComponents.labeledField("Cliente *", cmbCli),
                    UiComponents.labeledField("Estado Factura *", cmbEst),
                    UiComponents.labeledField("Método de Pago *", cmbMet),
                    UiComponents.labeledField("Consulta asociada (opcional)", cmbCons)
            );
            content.setPadding(new Insets(14));
            content.setPrefWidth(420);
            dialog.getDialogPane().setContent(content);

            dialog.setResultConverter(btn -> {
                if (btn == btnGuardar) {
                    Factura f = esNuevo ? new Factura() : existente;
                    f.setIdCliente(cmbCli.getValue().getNumIdentidad());
                    f.setIdEstadoFactura(cmbEst.getValue().getId());
                    f.setIdMetodoPago(cmbMet.getValue().getId());
                    f.setIdConsulta(cmbCons.getValue() != null ? cmbCons.getValue().getIdConsulta() : null);
                    return f;
                }
                return null;
            });

            dialog.showAndWait().ifPresent(f -> {
                try {
                    if (esNuevo) {
                        int id = dao.insertar(f);
                        f.setIdFactura(id);
                        cargar();
                        abrirDetalles(f);
                    } else {
                        dao.actualizar(f);
                        cargar();
                    }
                } catch (Exception ex) {
                    AlertUtil.sqlError("guardar factura", ex);
                }
            });
        } catch (Exception ex) {
            AlertUtil.sqlError("abrir formulario de factura", ex);
        }
    }

    private void abrirDetalles(Factura factura) {
        try {
            List<CatalogoItem> tiposItem = catalogoDAO.listar(CatalogoTipo.TIPO_ITEM, false);
            List<Servicio> servicios = servicioDAO.listar(false);
            List<Producto> productos = productoDAO.listar(false);

            Dialog<Void> dialog = new Dialog<>();
            dialog.setTitle("Detalles de Factura #" + factura.getIdFactura());
            dialog.getDialogPane().getButtonTypes().add(ButtonType.CLOSE);

            TableView<DetalleFactura> tbl = new TableView<>();
            tbl.setColumnResizePolicy(TableView.CONSTRAINED_RESIZE_POLICY_FLEX_LAST_COLUMN);
            tbl.setPrefHeight(220);

            TableColumn<DetalleFactura, String> cTipo = new TableColumn<>("Tipo");
            cTipo.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getTipoItemDescripcion()));
            TableColumn<DetalleFactura, String> cItem = new TableColumn<>("Servicio / Producto");
            cItem.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getDescripcionItem()));
            TableColumn<DetalleFactura, String> cCant = new TableColumn<>("Cant.");
            cCant.setCellValueFactory(d -> new SimpleStringProperty(d.getValue().getCantidad().toPlainString()));
            cCant.setMaxWidth(75);
            TableColumn<DetalleFactura, String> cPre = new TableColumn<>("Precio");
            cPre.setCellValueFactory(d -> new SimpleStringProperty("L. " + d.getValue().getPrecioUnitario()));
            TableColumn<DetalleFactura, String> cImp = new TableColumn<>("ISV");
            cImp.setCellValueFactory(d -> new SimpleStringProperty("L. " + d.getValue().getImpuesto()));
            TableColumn<DetalleFactura, String> cTot = new TableColumn<>("Total Línea");
            cTot.setCellValueFactory(d -> new SimpleStringProperty("L. " + d.getValue().getTotalLinea()));
            tbl.getColumns().addAll(cTipo, cItem, cCant, cPre, cImp, cTot);

            ToggleGroup grp = new ToggleGroup();
            RadioButton rbServ = new RadioButton("Servicio");
            rbServ.setToggleGroup(grp);
            rbServ.setSelected(true);
            RadioButton rbProd = new RadioButton("Producto");
            rbProd.setToggleGroup(grp);

            ComboBox<Servicio> cmbServ = new ComboBox<>(FXCollections.observableArrayList(servicios));
            cmbServ.setMaxWidth(Double.MAX_VALUE);
            if (!servicios.isEmpty()) cmbServ.getSelectionModel().selectFirst();

            ComboBox<Producto> cmbProd = new ComboBox<>(FXCollections.observableArrayList(productos));
            cmbProd.setMaxWidth(Double.MAX_VALUE);
            cmbProd.setDisable(true);
            if (!productos.isEmpty()) cmbProd.getSelectionModel().selectFirst();

            TextField txtCant = new TextField("1");
            TextField txtPrecio = new TextField(!servicios.isEmpty() ? servicios.getFirst().getPrecio().toPlainString() : "0.00");
            TextField txtDesc = new TextField("0.00");

            rbServ.setOnAction(e -> {
                cmbServ.setDisable(false);
                cmbProd.setDisable(true);
                if (cmbServ.getValue() != null) txtPrecio.setText(cmbServ.getValue().getPrecio().toPlainString());
            });
            rbProd.setOnAction(e -> {
                cmbServ.setDisable(true);
                cmbProd.setDisable(false);
                if (cmbProd.getValue() != null) txtPrecio.setText(cmbProd.getValue().getPrecioVenta().toPlainString());
            });
            cmbServ.setOnAction(e -> {
                if (rbServ.isSelected() && cmbServ.getValue() != null) txtPrecio.setText(cmbServ.getValue().getPrecio().toPlainString());
            });
            cmbProd.setOnAction(e -> {
                if (rbProd.isSelected() && cmbProd.getValue() != null) txtPrecio.setText(cmbProd.getValue().getPrecioVenta().toPlainString());
            });

            Button btnAdd = new Button("Agregar Ítem (ISV 15%)");
            btnAdd.getStyleClass().add("btn-primary");
            Button btnQuitar = new Button("Quitar Seleccionado");
            btnQuitar.getStyleClass().add("btn-danger");

            Runnable recargarDetalles = () -> {
                try {
                    tbl.setItems(FXCollections.observableArrayList(dao.listarDetalles(factura.getIdFactura())));
                    cargar();
                } catch (Exception ex) {
                    AlertUtil.sqlError("cargar detalles", ex);
                }
            };

            btnAdd.setOnAction(e -> {
                if (tiposItem.isEmpty()) {
                    AlertUtil.warning("Tipo de Ítem faltante", "Registra al menos un Tipo de Ítem (Servicio / Producto) en Mantenimiento.");
                    return;
                }
                try {
                    BigDecimal cant = new BigDecimal(txtCant.getText().trim());
                    BigDecimal precio = new BigDecimal(txtPrecio.getText().trim());
                    BigDecimal desc = new BigDecimal(txtDesc.getText().trim());
                    BigDecimal base = cant.multiply(precio).subtract(desc).max(BigDecimal.ZERO);
                    BigDecimal isv = base.multiply(new BigDecimal("0.15")).setScale(2, RoundingMode.HALF_UP);

                    DetalleFactura d = new DetalleFactura();
                    d.setIdFactura(factura.getIdFactura());
                    d.setCantidad(cant);
                    d.setPrecioUnitario(precio);
                    d.setDescuento(desc);
                    d.setImpuesto(isv);

                    if (rbServ.isSelected()) {
                        if (cmbServ.getValue() == null) return;
                        d.setIdServicio(cmbServ.getValue().getIdServicio());
                        d.setIdProducto(null);
                        int idTipo = tiposItem.stream()
                                .filter(ti -> ti.getNombre().toLowerCase().contains("serv"))
                                .findFirst().orElse(tiposItem.getFirst()).getId();
                        d.setIdTipoItem(idTipo);
                    } else {
                        if (cmbProd.getValue() == null) return;
                        d.setIdProducto(cmbProd.getValue().getIdProducto());
                        d.setIdServicio(null);
                        int idTipo = tiposItem.stream()
                                .filter(ti -> ti.getNombre().toLowerCase().contains("prod"))
                                .findFirst().orElse(tiposItem.getFirst()).getId();
                        d.setIdTipoItem(idTipo);
                    }

                    dao.insertarDetalle(d);
                    recargarDetalles.run();
                } catch (Exception ex) {
                    AlertUtil.sqlError("agregar detalle", ex);
                }
            });

            btnQuitar.setOnAction(e -> {
                DetalleFactura sel = tbl.getSelectionModel().getSelectedItem();
                if (sel == null) return;
                try {
                    dao.eliminarDetalle(sel.getIdDetalleFactura());
                    recargarDetalles.run();
                } catch (Exception ex) {
                    AlertUtil.sqlError("quitar detalle", ex);
                }
            });

            recargarDetalles.run();

            VBox content = new VBox(12,
                    new HBox(16, rbServ, rbProd),
                    new HBox(10, UiComponents.labeledField("Servicio", cmbServ), UiComponents.labeledField("Producto", cmbProd)),
                    new HBox(10, UiComponents.labeledField("Cantidad *", txtCant), UiComponents.labeledField("Precio Unit. (L.) *", txtPrecio), UiComponents.labeledField("Descuento (L.)", txtDesc)),
                    new HBox(10, btnAdd, btnQuitar),
                    tbl
            );
            content.setPadding(new Insets(14));
            content.setPrefWidth(680);
            dialog.getDialogPane().setContent(content);
            dialog.showAndWait();
        } catch (Exception ex) {
            AlertUtil.sqlError("gestionar detalles de factura", ex);
        }
    }
}
