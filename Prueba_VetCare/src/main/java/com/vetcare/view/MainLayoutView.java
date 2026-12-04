package com.vetcare.view;

import com.vetcare.dao.CatalogoTipo;
import com.vetcare.util.IconFactory;
import javafx.geometry.Insets;
import javafx.geometry.Pos;
import javafx.scene.Node;
import javafx.scene.control.Label;
import javafx.scene.control.ScrollPane;
import javafx.scene.layout.BorderPane;
import javafx.scene.layout.HBox;
import javafx.scene.layout.Priority;
import javafx.scene.layout.Region;
import javafx.scene.layout.StackPane;
import javafx.scene.layout.VBox;

import java.util.LinkedHashMap;
import java.util.Map;

/**
 * Contenedor principal con panel lateral Material Design, íconos de referencia
 * en cada opción y categoría colapsable "Mantenimiento" para los catálogos.
 */
public class MainLayoutView extends BorderPane {

    private final StackPane contentContainer = new StackPane();
    private final Map<String, HBox> navItems = new LinkedHashMap<>();
    private final Map<String, HBox> subNavItems = new LinkedHashMap<>();

    private final HBox mantenimientoHeader;
    private final StackPane chevronHolder = new StackPane();
    private final VBox mantenimientoBox = new VBox(3);
    private boolean mantenimientoExpandido = true;

    private final Label lblUsuarioNombre = new Label("Administrador");
    private final Label lblUsuarioRol = new Label("ADMIN");
    private final HBox btnCerrarSesion;

    public MainLayoutView() {
        // --- Header del Sidebar ---
        StackPane logoBadge = new StackPane(IconFactory.create(IconFactory.PETS, 20, "#FFFFFF"));
        logoBadge.getStyleClass().add("sidebar-logo-badge");

        Label lblApp = new Label("VetCare");
        lblApp.getStyleClass().add("sidebar-brand-title");
        Label lblAppSub = new Label("Clínica Veterinaria");
        lblAppSub.getStyleClass().add("sidebar-brand-subtitle");

        HBox brandBox = new HBox(11, logoBadge, new VBox(1, lblApp, lblAppSub));
        brandBox.setAlignment(Pos.CENTER_LEFT);
        brandBox.setPadding(new Insets(0, 6, 12, 6));

        Region dividerTop = new Region();
        dividerTop.getStyleClass().add("sidebar-divider");

        // --- Opciones principales con íconos ---
        VBox navList = new VBox(4);
        navList.setPadding(new Insets(10, 0, 10, 0));

        navList.getChildren().addAll(
                addNav("dashboard", "Inicio / Dashboard", IconFactory.DASHBOARD, "#2DD4BF"),
                addNav("clientes", "Clientes", IconFactory.CLIENTS, "#60A5FA"),
                addNav("pacientes", "Pacientes", IconFactory.PETS, "#34D399"),
                addNav("citas", "Citas", IconFactory.CALENDAR, "#A78BFA"),
                addNav("consultas", "Consultas Clínicas", IconFactory.MEDICAL, "#F472B6"),
                addNav("productos", "Productos e Inventario", IconFactory.INVENTORY, "#FBBF24"),
                addNav("servicios", "Servicios", IconFactory.SERVICES, "#38BDF8"),
                addNav("facturas", "Facturación", IconFactory.INVOICE, "#FB923C"),
                addNav("personal", "Personal y Usuarios", IconFactory.STAFF, "#94A3B8")
        );

        // --- Categoría colapsable: Mantenimiento (Catálogos) ---
        chevronHolder.getChildren().setAll(IconFactory.create(IconFactory.CHEVRON_DOWN, 16, "#94A3B8"));
        Label lblMant = new Label("Mantenimiento");
        lblMant.getStyleClass().add("nav-item-label");

        mantenimientoHeader = new HBox(8,
                chevronHolder,
                IconFactory.create(IconFactory.SETTINGS, 16, "#94A3B8"),
                lblMant
        );
        mantenimientoHeader.getStyleClass().add("nav-item");
        mantenimientoHeader.setAlignment(Pos.CENTER_LEFT);
        mantenimientoHeader.setOnMouseClicked(e -> toggleMantenimiento());

        mantenimientoBox.getStyleClass().add("nav-collapsible-box");
        String[] palette = {
                "#FBBF24", "#F472B6", "#60A5FA", "#34D399", "#A78BFA", "#FB7185",
                "#38BDF8", "#2DD4BF", "#F59E0B", "#EAB308", "#22C55E", "#818CF8",
                "#FB923C", "#14B8A6", "#F97316", "#EC4899"
        };
        int idx = 0;
        for (CatalogoTipo tipo : CatalogoTipo.values()) {
            String color = palette[idx % palette.length];
            mantenimientoBox.getChildren().add(addSubNav("cat:" + tipo.name(), tipo.titulo, tipo.icono, color));
            idx++;
        }
        mantenimientoBox.getChildren().add(addSubNav("medicamentos", "Medicamentos", IconFactory.PILL, "#38BDF8"));

        navList.getChildren().addAll(mantenimientoHeader, mantenimientoBox);

        ScrollPane navScroll = new ScrollPane(navList);
        navScroll.setFitToWidth(true);
        navScroll.setHbarPolicy(ScrollPane.ScrollBarPolicy.NEVER);
        navScroll.getStyleClass().add("sidebar-scroll");
        VBox.setVgrow(navScroll, Priority.ALWAYS);

        // --- Footer del Sidebar (Usuario + Cerrar Sesión) ---
        Region dividerBottom = new Region();
        dividerBottom.getStyleClass().add("sidebar-divider");

        StackPane avatar = new StackPane(IconFactory.create(IconFactory.STAFF, 18, "#E2E8F0"));
        avatar.setStyle("-fx-background-color: #1E293B; -fx-background-radius: 20; -fx-min-width: 34; -fx-min-height: 34;");

        lblUsuarioNombre.getStyleClass().add("sidebar-user-name");
        lblUsuarioRol.getStyleClass().add("sidebar-user-role");

        HBox userInfo = new HBox(10, avatar, new VBox(1, lblUsuarioNombre, lblUsuarioRol));
        userInfo.setAlignment(Pos.CENTER_LEFT);
        userInfo.setPadding(new Insets(10, 6, 4, 6));

        Label lblLogout = new Label("Cerrar Sesión");
        lblLogout.getStyleClass().add("btn-logout-label");
        btnCerrarSesion = new HBox(10, IconFactory.create(IconFactory.LOGOUT, 16, "#F87171"), lblLogout);
        btnCerrarSesion.getStyleClass().add("btn-logout");
        btnCerrarSesion.setAlignment(Pos.CENTER_LEFT);

        VBox sidebar = new VBox(8, brandBox, dividerTop, navScroll, dividerBottom, userInfo, btnCerrarSesion);
        sidebar.getStyleClass().add("sidebar");
        sidebar.setPrefWidth(252);
        sidebar.setMinWidth(252);

        setLeft(sidebar);
        setCenter(contentContainer);
    }

    private HBox addNav(String key, String text, String svgIcon, String iconColor) {
        Label lbl = new Label(text);
        lbl.getStyleClass().add("nav-item-label");
        HBox item = new HBox(11, IconFactory.create(svgIcon, 17, iconColor), lbl);
        item.getStyleClass().add("nav-item");
        item.setAlignment(Pos.CENTER_LEFT);
        navItems.put(key, item);
        return item;
    }

    private HBox addSubNav(String key, String text, String svgIcon, String iconColor) {
        Label lbl = new Label(text);
        lbl.getStyleClass().add("nav-sub-label");
        HBox item = new HBox(10, IconFactory.create(svgIcon, 14, iconColor), lbl);
        item.getStyleClass().add("nav-sub-item");
        item.setAlignment(Pos.CENTER_LEFT);
        subNavItems.put(key, item);
        return item;
    }

    private void toggleMantenimiento() {
        mantenimientoExpandido = !mantenimientoExpandido;
        mantenimientoBox.setVisible(mantenimientoExpandido);
        mantenimientoBox.setManaged(mantenimientoExpandido);
        chevronHolder.getChildren().setAll(IconFactory.create(
                mantenimientoExpandido ? IconFactory.CHEVRON_DOWN : IconFactory.CHEVRON_RIGHT,
                16, "#94A3B8"
        ));
    }

    public void setActiveKey(String key) {
        navItems.forEach((k, box) -> {
            box.getStyleClass().remove("nav-item-active");
            if (k.equals(key)) box.getStyleClass().add("nav-item-active");
        });
        subNavItems.forEach((k, box) -> {
            box.getStyleClass().remove("nav-sub-item-active");
            if (k.equals(key)) box.getStyleClass().add("nav-sub-item-active");
        });
    }

    public void setContent(Node node) {
        contentContainer.getChildren().setAll(node);
    }

    public Map<String, HBox> getNavItems() { return navItems; }
    public Map<String, HBox> getSubNavItems() { return subNavItems; }
    public Label getLblUsuarioNombre() { return lblUsuarioNombre; }
    public Label getLblUsuarioRol() { return lblUsuarioRol; }
    public HBox getBtnCerrarSesion() { return btnCerrarSesion; }
}
