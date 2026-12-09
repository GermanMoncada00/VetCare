package com.vetcare.view;

import com.vetcare.dao.ClienteDAO;
import com.vetcare.dao.FacturaDAO;
import com.vetcare.model.Cliente;
import com.vetcare.model.DetalleFactura;
import com.vetcare.model.Factura;
import com.vetcare.util.AlertUtil;
import com.vetcare.util.AppIconUtil;
import com.vetcare.util.IconFactory;
import javafx.geometry.HPos;
import javafx.geometry.Insets;
import javafx.geometry.Pos;
import javafx.print.PageLayout;
import javafx.print.PrinterJob;
import javafx.scene.Node;
import javafx.scene.control.Button;
import javafx.scene.control.ButtonType;
import javafx.scene.control.Dialog;
import javafx.scene.control.Label;
import javafx.scene.control.ScrollPane;
import javafx.scene.layout.ColumnConstraints;
import javafx.scene.layout.GridPane;
import javafx.scene.layout.HBox;
import javafx.scene.layout.Priority;
import javafx.scene.layout.Region;
import javafx.scene.layout.VBox;
import javafx.scene.transform.Scale;
import javafx.stage.Window;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.List;

/**
 * Diálogo de vista previa ordenada e impresión individual de una factura
 * utilizando exclusivamente los datos ya almacenados en el sistema.
 */
public final class FacturaImpresionDialog {

    private static final DateTimeFormatter FMT_FECHA = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm");
    private static final double ANCHO_HOJA = 760;

    private FacturaImpresionDialog() {
    }

    public static void mostrar(Factura facturaSeleccionada, Window owner) {
        if (facturaSeleccionada == null) {
            AlertUtil.warning("Selección", "Selecciona una factura para imprimir.");
            return;
        }

        try {
            FacturaDAO facturaDAO = new FacturaDAO();
            Factura factura = completarFactura(facturaDAO, facturaSeleccionada);
            List<DetalleFactura> detalles = facturaDAO.listarDetalles(factura.getIdFactura());
            Cliente cliente = buscarCliente(factura.getIdCliente());

            VBox hojaFactura = construirHojaFactura(factura, cliente, detalles);

            ScrollPane scroll = new ScrollPane(hojaFactura);
            scroll.setFitToWidth(true);
            scroll.setPrefViewportWidth(810);
            scroll.setPrefViewportHeight(580);
            scroll.setStyle("-fx-background: #F1F5F9; -fx-background-color: #F1F5F9; -fx-border-color: transparent;");

            Dialog<Void> dialog = new Dialog<>();
            AppIconUtil.configurarDialogo(dialog, owner);
            dialog.setTitle("Imprimir Factura #" + factura.getIdFactura());
            dialog.getDialogPane().getButtonTypes().add(ButtonType.CLOSE);
            dialog.getDialogPane().setStyle("-fx-background-color: #F1F5F9;");

            Button btnImprimir = UiComponents.iconButton("Imprimir", IconFactory.PRINT, "#FFFFFF", "btn-primary");
            btnImprimir.setOnAction(e -> imprimirHoja(hojaFactura, factura.getIdFactura(), dialog));

            Label lblAyuda = new Label("Vista previa lista para imprimir (o guardar como PDF desde el diálogo del sistema).");
            lblAyuda.setStyle("-fx-text-fill: #475569; -fx-font-size: 12px;");
            Region spacer = new Region();
            HBox.setHgrow(spacer, Priority.ALWAYS);

            HBox barraImpresion = new HBox(10, lblAyuda, spacer, btnImprimir);
            barraImpresion.setAlignment(Pos.CENTER_LEFT);
            barraImpresion.setPadding(new Insets(4, 2, 0, 2));

            VBox contenedor = new VBox(12, scroll, barraImpresion);
            contenedor.setPadding(new Insets(14));
            dialog.getDialogPane().setContent(contenedor);

            Node closeBtn = dialog.getDialogPane().lookupButton(ButtonType.CLOSE);
            if (closeBtn instanceof Button b) {
                b.setText("Cerrar");
                b.getStyleClass().add("btn-secondary");
            }

            dialog.showAndWait();
        } catch (Exception ex) {
            AlertUtil.sqlError("cargar la factura para impresión", ex);
        }
    }

    private static Factura completarFactura(FacturaDAO facturaDAO, Factura base) {
        boolean faltanCampos = base.getIdCliente() == null
                || base.getUsuarioResponsable() == null
                || base.getIdCierre() == null;
        if (!faltanCampos) {
            return base;
        }
        try {
            return facturaDAO.listar(true).stream()
                    .filter(f -> f.getIdFactura() == base.getIdFactura())
                    .findFirst()
                    .orElse(base);
        } catch (Exception ignored) {
            return base;
        }
    }

    private static Cliente buscarCliente(String idCliente) {
        if (idCliente == null || idCliente.isBlank()) {
            return null;
        }
        try {
            ClienteDAO clienteDAO = new ClienteDAO();
            return clienteDAO.listar(true).stream()
                    .filter(c -> idCliente.equalsIgnoreCase(c.getNumIdentidad()))
                    .findFirst()
                    .orElse(null);
        } catch (Exception ignored) {
            return null;
        }
    }

    private static VBox construirHojaFactura(Factura factura, Cliente cliente, List<DetalleFactura> detalles) {
        VBox hoja = new VBox(16);
        hoja.setPadding(new Insets(28, 32, 28, 32));
        hoja.setMinWidth(ANCHO_HOJA);
        hoja.setPrefWidth(ANCHO_HOJA);
        hoja.setMaxWidth(ANCHO_HOJA);
        hoja.setStyle("-fx-background-color: #FFFFFF; -fx-border-color: #CBD5E1; "
                + "-fx-border-width: 1; -fx-border-radius: 8; -fx-background-radius: 8;");

        hoja.getChildren().addAll(
                construirEncabezado(factura),
                crearSeparador(),
                construirSeccionDatos(factura, cliente),
                crearSeparador(),
                construirTablaDetalles(factura, detalles),
                crearSeparador(),
                construirSeccionTotales(factura),
                construirPieDocumento()
        );
        return hoja;
    }

    private static HBox construirEncabezado(Factura factura) {
        var logo = AppIconUtil.crearIconoApp(44);
        Label lblClinica = new Label("VET-CARE");
        lblClinica.setStyle("-fx-font-size: 20px; -fx-font-weight: bold; -fx-text-fill: #0D3538;");
        Label lblSub = new Label("Clínica Veterinaria · Comprobante de Factura");
        lblSub.setStyle("-fx-font-size: 12px; -fx-text-fill: #64748B;");
        VBox brandText = new VBox(2, lblClinica, lblSub);
        HBox brandBox = new HBox(12, logo, brandText);
        brandBox.setAlignment(Pos.CENTER_LEFT);

        Label lblNum = new Label("FACTURA #" + factura.getIdFactura());
        lblNum.setStyle("-fx-font-size: 16px; -fx-font-weight: bold; -fx-text-fill: #0F172A;");

        String fechaTxt = factura.getFechaEmision() != null ? FMT_FECHA.format(factura.getFechaEmision()) : "-";
        Label lblFecha = new Label("Emisión: " + fechaTxt);
        lblFecha.setStyle("-fx-font-size: 12px; -fx-text-fill: #475569;");

        String estado = valorTexto(factura.getEstadoFactura(), "Registrada");
        Label lblEstado = new Label(estado.toUpperCase());
        lblEstado.setStyle(estiloEstado(estado));

        VBox rightBox = new VBox(4, lblNum, lblFecha, lblEstado);
        rightBox.setAlignment(Pos.CENTER_RIGHT);

        Region spacer = new Region();
        HBox.setHgrow(spacer, Priority.ALWAYS);

        HBox header = new HBox(12, brandBox, spacer, rightBox);
        header.setAlignment(Pos.CENTER_LEFT);
        return header;
    }

    private static VBox construirSeccionDatos(Factura factura, Cliente cliente) {
        Label lblTitulo = new Label("DATOS DEL CLIENTE Y FACTURACIÓN");
        lblTitulo.setStyle("-fx-font-size: 11px; -fx-font-weight: bold; -fx-text-fill: #0D9488;");

        GridPane grid = new GridPane();
        grid.setHgap(18);
        grid.setVgap(6);

        ColumnConstraints col1 = new ColumnConstraints();
        col1.setPercentWidth(52);
        ColumnConstraints col2 = new ColumnConstraints();
        col2.setPercentWidth(48);
        grid.getColumnConstraints().addAll(col1, col2);

        String nombreCliente = valorTexto(factura.getNombreCliente(),
                cliente != null ? cliente.getNombreCompleto().trim() : "-");
        String identidad = valorTexto(factura.getIdCliente(),
                cliente != null ? cliente.getNumIdentidad() : "-");
        String telefono = cliente != null ? valorTexto(cliente.getTelefono(), "-") : "-";
        String direccion = cliente != null ? valorTexto(cliente.getDireccion(), "-") : "-";
        String metodoPago = valorTexto(factura.getMetodoPago(), "-");
        String responsable = valorTexto(factura.getUsuarioResponsable(), "-");
        String caja = factura.getIdCierre() != null
                ? "#" + factura.getIdCierre() + (factura.getEstadoCaja() != null ? " (" + factura.getEstadoCaja() + ")" : "")
                : "-";
        String consulta = factura.getIdConsulta() != null ? "#" + factura.getIdConsulta() : "No asociada";

        grid.add(campoDato("Cliente:", nombreCliente), 0, 0);
        grid.add(campoDato("Método de pago:", metodoPago), 1, 0);
        grid.add(campoDato("Identidad / RTN:", identidad), 0, 1);
        grid.add(campoDato("Caja / Cierre:", caja), 1, 1);
        grid.add(campoDato("Teléfono:", telefono), 0, 2);
        grid.add(campoDato("Responsable:", responsable), 1, 2);
        grid.add(campoDato("Dirección:", direccion), 0, 3);
        grid.add(campoDato("Consulta:", consulta), 1, 3);

        if (!factura.isActivo()) {
            Label lblInactiva = new Label("Registro inactivo en el sistema");
            lblInactiva.setStyle("-fx-font-size: 11px; -fx-font-weight: bold; -fx-text-fill: #B91C1C;");
            return new VBox(8, lblTitulo, grid, lblInactiva);
        }
        return new VBox(8, lblTitulo, grid);
    }

    private static VBox construirTablaDetalles(Factura factura, List<DetalleFactura> detalles) {
        Label lblTitulo = new Label("DETALLE DE SERVICIOS Y PRODUCTOS");
        lblTitulo.setStyle("-fx-font-size: 11px; -fx-font-weight: bold; -fx-text-fill: #0D9488;");

        GridPane tabla = new GridPane();
        tabla.setMaxWidth(Double.MAX_VALUE);
        tabla.setStyle("-fx-background-color: #FFFFFF; -fx-border-color: #E2E8F0; "
                + "-fx-border-width: 1; -fx-border-radius: 6; -fx-background-radius: 6;");

        // Ancho interior disponible: 760 - 64 (padding) - 2 (bordes) = 694 px
        double[] minWidths = {34, 76, 150, 56, 92, 80, 80, 94};
        for (int i = 0; i < minWidths.length; i++) {
            ColumnConstraints cc = new ColumnConstraints();
            cc.setMinWidth(minWidths[i]);
            if (i == 2) {
                cc.setPrefWidth(180);
                cc.setHgrow(Priority.ALWAYS);
            } else {
                cc.setPrefWidth(minWidths[i]);
                cc.setHgrow(Priority.NEVER);
            }
            tabla.getColumnConstraints().add(cc);
        }

        String[] headers = {"#", "Tipo", "Descripción", "Cant.", "Precio Unit.", "Desc.", "ISV", "Total"};
        for (int c = 0; c < headers.length; c++) {
            Label h = new Label(headers[c]);
            h.setMaxWidth(Double.MAX_VALUE);
            h.setMinWidth(Region.USE_PREF_SIZE);
            h.setPadding(new Insets(8, 8, 8, 8));
            h.setStyle("-fx-background-color: #F1F5F9; -fx-font-size: 11.5px; -fx-font-weight: bold; "
                    + "-fx-text-fill: #334155; -fx-border-color: transparent transparent #CBD5E1 transparent; "
                    + "-fx-border-width: 0 0 1.5 0;");
            if (c >= 3) {
                h.setAlignment(Pos.CENTER_RIGHT);
                GridPane.setHalignment(h, HPos.RIGHT);
            }
            tabla.add(h, c, 0);
        }

        if (detalles == null || detalles.isEmpty()) {
            String fallback = (factura.getTipoServicio() != null && !factura.getTipoServicio().isBlank())
                    ? "Sin ítems detallados (" + factura.getTipoServicio() + ")"
                    : "No hay ítems registrados en esta factura.";
            Label lblVacio = new Label(fallback);
            lblVacio.setPadding(new Insets(12, 10, 12, 10));
            lblVacio.setStyle("-fx-text-fill: #64748B; -fx-font-size: 12px;");
            tabla.add(lblVacio, 0, 1, headers.length, 1);
            return new VBox(8, lblTitulo, tabla);
        }

        for (int i = 0; i < detalles.size(); i++) {
            DetalleFactura d = detalles.get(i);
            int row = i + 1;
            String bg = (i % 2 == 0) ? "#FFFFFF" : "#F8FAFC";

            String cantStr = d.getCantidad() != null ? d.getCantidad().stripTrailingZeros().toPlainString() : "0";
            String[] valores = {
                String.valueOf(row),
                valorTexto(d.getTipoItemDescripcion(), "-"),
                valorTexto(d.getDescripcionItem(), "-"),
                cantStr,
                formatoMoneda(d.getPrecioUnitario()),
                formatoMoneda(d.getDescuento()),
                formatoMoneda(d.getImpuesto()),
                formatoMoneda(d.getTotalLinea())
            };

            for (int c = 0; c < valores.length; c++) {
                Label cell = new Label(valores[c]);
                cell.setMaxWidth(Double.MAX_VALUE);
                if (c == 2) {
                    cell.setWrapText(true);
                } else {
                    cell.setMinWidth(Region.USE_PREF_SIZE);
                }
                cell.setPadding(new Insets(8, 8, 8, 8));
                String weight = (c == 7) ? "bold" : "normal";
                cell.setStyle("-fx-background-color: " + bg + "; -fx-font-size: 12px; "
                        + "-fx-font-weight: " + weight + "; -fx-text-fill: #0F172A; "
                        + "-fx-border-color: transparent transparent #E2E8F0 transparent; "
                        + "-fx-border-width: 0 0 1 0;");
                if (c >= 3) {
                    cell.setAlignment(Pos.CENTER_RIGHT);
                    GridPane.setHalignment(cell, HPos.RIGHT);
                }
                tabla.add(cell, c, row);
            }
        }

        return new VBox(8, lblTitulo, tabla);
    }

    private static HBox construirSeccionTotales(Factura factura) {
        GridPane totales = new GridPane();
        totales.setHgap(24);
        totales.setVgap(5);
        totales.setPadding(new Insets(8, 12, 8, 12));
        totales.setStyle("-fx-background-color: #F8FAFC; -fx-border-color: #E2E8F0; "
                + "-fx-border-radius: 6; -fx-background-radius: 6;");

        agregarFilaTotal(totales, 0, "Subtotal:", formatoMoneda(factura.getSubtotal()), false);
        agregarFilaTotal(totales, 1, "Descuento:", formatoMoneda(factura.getDescuento()), false);
        agregarFilaTotal(totales, 2, "ISV (Impuesto):", formatoMoneda(factura.getImpuesto()), false);
        agregarFilaTotal(totales, 3, "TOTAL A PAGAR:", formatoMoneda(factura.getTotal()), true);

        Region spacer = new Region();
        HBox.setHgrow(spacer, Priority.ALWAYS);

        HBox row = new HBox(spacer, totales);
        row.setAlignment(Pos.CENTER_RIGHT);
        return row;
    }

    private static void agregarFilaTotal(GridPane grid, int row, String etiqueta, String valor, boolean destacado) {
        Label lblEt = new Label(etiqueta);
        Label lblVal = new Label(valor);

        if (destacado) {
            lblEt.setStyle("-fx-font-size: 14px; -fx-font-weight: bold; -fx-text-fill: #0D3538;");
            lblVal.setStyle("-fx-font-size: 14px; -fx-font-weight: bold; -fx-text-fill: #0D3538;");
        } else {
            lblEt.setStyle("-fx-font-size: 12px; -fx-text-fill: #475569;");
            lblVal.setStyle("-fx-font-size: 12px; -fx-font-weight: 600; -fx-text-fill: #0F172A;");
        }

        GridPane.setHalignment(lblEt, HPos.LEFT);
        GridPane.setHalignment(lblVal, HPos.RIGHT);
        grid.add(lblEt, 0, row);
        grid.add(lblVal, 1, row);
    }

    private static VBox construirPieDocumento() {
        Label lblGracias = new Label("Gracias por confiar en VetCare para el cuidado de su mascota.");
        lblGracias.setStyle("-fx-font-size: 11.5px; -fx-font-weight: 600; -fx-text-fill: #334155;");
        Label lblImpreso = new Label("Impreso el " + FMT_FECHA.format(LocalDateTime.now()));
        lblImpreso.setStyle("-fx-font-size: 10.5px; -fx-text-fill: #94A3B8;");

        VBox footer = new VBox(2, lblGracias, lblImpreso);
        footer.setAlignment(Pos.CENTER);
        footer.setPadding(new Insets(8, 0, 0, 0));
        return footer;
    }

    private static HBox campoDato(String etiqueta, String valor) {
        Label lblE = new Label(etiqueta);
        lblE.setStyle("-fx-font-size: 12px; -fx-font-weight: bold; -fx-text-fill: #475569;");
        lblE.setMinWidth(Region.USE_PREF_SIZE);

        Label lblV = new Label(valor);
        lblV.setWrapText(true);
        lblV.setStyle("-fx-font-size: 12px; -fx-text-fill: #0F172A;");

        HBox box = new HBox(6, lblE, lblV);
        box.setAlignment(Pos.TOP_LEFT);
        return box;
    }

    private static Region crearSeparador() {
        Region sep = new Region();
        sep.setMinHeight(1);
        sep.setPrefHeight(1);
        sep.setMaxHeight(1);
        sep.setStyle("-fx-background-color: #E2E8F0;");
        return sep;
    }

    private static String formatoMoneda(BigDecimal monto) {
        BigDecimal val = monto != null ? monto.setScale(2, RoundingMode.HALF_UP) : BigDecimal.ZERO.setScale(2);
        return "L. " + val.toPlainString();
    }

    private static String valorTexto(String valor, String respaldo) {
        return (valor != null && !valor.isBlank()) ? valor : respaldo;
    }

    private static String estiloEstado(String estado) {
        String lower = estado.toLowerCase();
        if (lower.contains("pagad")) {
            return "-fx-background-color: #DCFCE7; -fx-text-fill: #15803D; -fx-font-size: 11px; "
                    + "-fx-font-weight: bold; -fx-padding: 3 10 3 10; -fx-background-radius: 12;";
        }
        if (lower.contains("anulad") || lower.contains("cancel")) {
            return "-fx-background-color: #FEE2E2; -fx-text-fill: #B91C1C; -fx-font-size: 11px; "
                    + "-fx-font-weight: bold; -fx-padding: 3 10 3 10; -fx-background-radius: 12;";
        }
        return "-fx-background-color: #FEF3C7; -fx-text-fill: #B45309; -fx-font-size: 11px; "
                + "-fx-font-weight: bold; -fx-padding: 3 10 3 10; -fx-background-radius: 12;";
    }

    private static void imprimirHoja(Node hoja, int idFactura, Dialog<?> dialog) {
        PrinterJob job = PrinterJob.createPrinterJob();
        if (job == null) {
            AlertUtil.warning("Sin impresora disponible",
                    "No se detectó ninguna impresora en el equipo. Habilita una impresora o 'Microsoft Print to PDF' para imprimir.");
            return;
        }

        Window win = dialog.getDialogPane().getScene() != null ? dialog.getDialogPane().getScene().getWindow() : null;
        if (!job.showPrintDialog(win)) {
            return;
        }

        hoja.applyCss();
        double nodeWidth = hoja.getBoundsInParent().getWidth();
        double nodeHeight = hoja.getBoundsInParent().getHeight();
        if (nodeWidth <= 0 || nodeHeight <= 0) {
            nodeWidth = ANCHO_HOJA;
            nodeHeight = 600;
        }

        PageLayout pageLayout = job.getJobSettings().getPageLayout();
        double scaleX = pageLayout.getPrintableWidth() / nodeWidth;
        double scaleY = pageLayout.getPrintableHeight() / nodeHeight;
        double scaleFactor = Math.min(1.0, Math.min(scaleX, scaleY));

        Scale scale = new Scale(scaleFactor, scaleFactor);
        hoja.getTransforms().add(scale);
        try {
            boolean impreso = job.printPage(pageLayout, hoja);
            if (impreso) {
                job.endJob();
                AlertUtil.info("Impresión enviada", "La factura #" + idFactura + " fue enviada correctamente a imprimir.");
            } else {
                AlertUtil.warning("Impresión cancelada", "No se pudo completar el trabajo de impresión.");
            }
        } finally {
            hoja.getTransforms().remove(scale);
        }
    }
}
