package com.vetcare.controller;

import com.vetcare.config.AccessControl;
import com.vetcare.dao.MedicamentoDAO;
import com.vetcare.model.Medicamento;
import com.vetcare.util.AlertUtil;
import com.vetcare.util.AppIconUtil;
import com.vetcare.util.IconFactory;
import com.vetcare.util.ProductImageManager;
import com.vetcare.view.MedicamentoView;
import com.vetcare.view.UiComponents;
import javafx.collections.FXCollections;
import javafx.collections.ObservableList;
import javafx.collections.transformation.FilteredList;
import javafx.geometry.Insets;
import javafx.geometry.Pos;
import javafx.scene.control.Button;
import javafx.scene.control.ButtonBar;
import javafx.scene.control.ButtonType;
import javafx.scene.control.DatePicker;
import javafx.scene.control.Dialog;
import javafx.scene.control.Label;
import javafx.scene.control.TextArea;
import javafx.scene.control.TextField;
import javafx.scene.image.ImageView;
import javafx.scene.layout.HBox;
import javafx.scene.layout.Priority;
import javafx.scene.layout.StackPane;
import javafx.scene.layout.VBox;
import javafx.scene.shape.Rectangle;
import javafx.stage.FileChooser;

import java.io.File;
import java.time.LocalDate;
import java.util.concurrent.atomic.AtomicBoolean;
import java.util.concurrent.atomic.AtomicReference;

public class MedicamentoController {

    private final MedicamentoView view;
    private final MedicamentoDAO dao = new MedicamentoDAO();
    private final ObservableList<Medicamento> master = FXCollections.observableArrayList();
    private final FilteredList<Medicamento> filtered;

    public MedicamentoController(MedicamentoView view) {
        this.view = view;
        this.filtered = new FilteredList<>(master, m -> true);
        view.getTabla().setItems(filtered);

        boolean puedeModificar = AccessControl.puedeModificarMedicamentos();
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
            filtered.setPredicate(m -> t.isEmpty()
                    || m.getNombreMedicamento().toLowerCase().contains(t)
                    || (m.getPresentacion() != null && m.getPresentacion().toLowerCase().contains(t)));
        });
        view.getBtnNuevo().setOnAction(e -> {
            if (!AccessControl.verificarPermisoConAlerta(AccessControl.puedeModificarMedicamentos(), "registrar medicamentos")) {
                return;
            }
            abrirFormulario(null);
        });
        view.getBtnEditar().setOnAction(e -> {
            if (!AccessControl.verificarPermisoConAlerta(AccessControl.puedeModificarMedicamentos(), "editar medicamentos")) {
                return;
            }
            Medicamento sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección", "Selecciona un medicamento.");
                return;
            }
            abrirFormulario(sel);
        });
        view.getBtnEliminar().setOnAction(e -> {
            if (!AccessControl.verificarPermisoConAlerta(AccessControl.puedeModificarMedicamentos(), "desactivar medicamentos")) {
                return;
            }
            Medicamento sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                return;
            }
            if (AlertUtil.confirm("Eliminado Lógico", "¿Desactivar el medicamento '" + sel.getNombreMedicamento() + "'?")) {
                try {
                    dao.eliminar(sel.getIdMedicamento());
                    cargar();
                } catch (Exception ex) {
                    AlertUtil.sqlError("desactivar medicamento", ex);
                }
            }
        });
        view.getBtnRestaurar().setOnAction(e -> {
            if (!AccessControl.verificarPermisoConAlerta(AccessControl.puedeModificarMedicamentos(), "restaurar medicamentos")) {
                return;
            }
            Medicamento sel = view.getTabla().getSelectionModel().getSelectedItem();
            if (sel == null) {
                return;
            }
            try {
                dao.restaurar(sel.getIdMedicamento());
                cargar();
            } catch (Exception ex) {
                AlertUtil.sqlError("restaurar medicamento", ex);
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
            boolean incluirInactivos = AccessControl.puedeModificarMedicamentos() && view.getChkInactivos().isSelected();
            master.setAll(dao.listar(incluirInactivos));
        } catch (Exception ex) {
            AlertUtil.sqlError("cargar medicamentos", ex);
        }
    }

    private void abrirFormulario(Medicamento existente) {
        boolean esNuevo = (existente == null);
        Dialog<Medicamento> dialog = new Dialog<>();
        AppIconUtil.configurarDialogo(dialog);
        dialog.setTitle(esNuevo ? "Nuevo Medicamento" : "Editar Medicamento");
        ButtonType btnGuardar = new ButtonType("Guardar", ButtonBar.ButtonData.OK_DONE);
        dialog.getDialogPane().getButtonTypes().addAll(btnGuardar, ButtonType.CANCEL);

        TextField txtNombre = new TextField(esNuevo ? "" : existente.getNombreMedicamento());
        TextField txtPres = new TextField(esNuevo || existente.getPresentacion() == null ? "" : existente.getPresentacion());
        TextArea txtDesc = new TextArea(esNuevo || existente.getDescripcion() == null ? "" : existente.getDescripcion());
        txtDesc.setPrefRowCount(2);
        DatePicker dpFab = new DatePicker(esNuevo ? LocalDate.now().minusMonths(1) : existente.getFechaFabricacion());
        DatePicker dpVen = new DatePicker(esNuevo ? LocalDate.now().plusYears(1) : existente.getFechaVencimiento());

        // --- Gestión de imagen del medicamento (previsualización, seleccionar, cambiar, eliminar) ---
        String rutaOriginal = esNuevo ? null : existente.getRutaImagen();
        AtomicReference<File> archivoSeleccionado = new AtomicReference<>(null);
        AtomicBoolean imagenEliminada = new AtomicBoolean(false);

        ImageView previewView = new ImageView(
                ProductImageManager.cargarImagen(rutaOriginal, ProductImageManager.MEDICAMENTOS_IMAGES_DIR, 200, 200)
        );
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
            chooser.setTitle("Seleccionar imagen del medicamento");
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
            previewView.setImage(ProductImageManager.cargarImagenPredeterminada(
                    ProductImageManager.MEDICAMENTOS_IMAGES_DIR, 200, 200));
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
                UiComponents.labeledField("Imagen del medicamento", imagePanel),
                UiComponents.labeledField("Nombre *", txtNombre),
                UiComponents.labeledField("Presentación", txtPres),
                new HBox(10, UiComponents.labeledField("Fabricación *", dpFab), UiComponents.labeledField("Vencimiento *", dpVen)),
                UiComponents.labeledField("Descripción", txtDesc)
        );
        content.setPadding(new Insets(14));
        content.setPrefWidth(520);
        dialog.getDialogPane().setContent(content);

        dialog.setResultConverter(btn -> {
            if (btn == btnGuardar) {
                if (dpFab.getValue() == null || dpVen.getValue() == null) {
                    AlertUtil.warning("Fechas requeridas", "Selecciona las fechas de fabricación y vencimiento.");
                    return null;
                }
                Medicamento m = new Medicamento();
                if (!esNuevo) {
                    m.setIdMedicamento(existente.getIdMedicamento());
                }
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
            String nuevaRutaCopiada = null;
            try {
                if (archivoSeleccionado.get() != null) {
                    nuevaRutaCopiada = ProductImageManager.guardarImagenMedicamento(archivoSeleccionado.get());
                    m.setRutaImagen(nuevaRutaCopiada);
                } else if (imagenEliminada.get()) {
                    m.setRutaImagen(null);
                } else {
                    m.setRutaImagen(rutaOriginal);
                }

                if (esNuevo) {
                    dao.insertar(m);
                } else {
                    dao.actualizar(m);
                }

                if ((nuevaRutaCopiada != null || imagenEliminada.get())
                        && ProductImageManager.tieneImagenPersonalizada(rutaOriginal)) {
                    ProductImageManager.eliminarImagenAnterior(rutaOriginal);
                }

                cargar();
            } catch (Exception ex) {
                if (nuevaRutaCopiada != null) {
                    ProductImageManager.eliminarImagenAnterior(nuevaRutaCopiada);
                }
                AlertUtil.sqlError("guardar medicamento", ex);
            }
        });
    }
}
