package com.vetcare.view;

import com.vetcare.config.AccessControl;
import com.vetcare.dao.CatalogoTipo;
import com.vetcare.util.AppIconUtil;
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
 * Contenedor principal con panel lateral dinámico según el rol autenticado,
 * íconos de referencia en cada opción, categoría colapsable "Mantenimiento" y
 * perfil de usuario fijo en la parte inferior.
 */
public class MainLayoutView extends BorderPane {

    private final StackPane contentContainer = new StackPane();
    private final Map<String, HBox> navItems = new LinkedHashMap<>();
    private final Map<String, HBox> subNavItems = new LinkedHashMap<>();

    private final StackPane chevronHolder = new StackPane();
    private final VBox mantenimientoBox = new VBox(3);
    private boolean mantenimientoExpandido = false;

    private final UserProfileWidget profileWidget = new UserProfileWidget();

    public MainLayoutView() {
        // --- Header del Sidebar ---
        StackPane logoBadge = new StackPane(AppIconUtil.crearIconoApp(38));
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

        // --- Construcción dinámica de opciones según rol (AccessControl) ---
        VBox navList = new VBox(4);
        navList.setPadding(new Insets(10, 0, 10, 0));

        if (AccessControl.isRecepcionista()) {
            // Orden específico del rol Recepcionista:
            // 1. Citas, 2. Medicamentos, 3. Vacunas, 4. Pacientes, 5. Facturación, 6. Servicios
            agregarSiAutorizado(navList, "citas", "Citas", IconFactory.CALENDAR, "#A78BFA");
            agregarSiAutorizado(navList, "medicamentos", "Medicamentos", IconFactory.PILL, "#38BDF8");
            agregarSiAutorizado(navList, "cat:VACUNA", "Vacunas", IconFactory.PILL, "#EC4899");
            agregarSiAutorizado(navList, "pacientes", "Pacientes", IconFactory.PETS, "#34D399");
            agregarSiAutorizado(navList, "facturas", "Facturación", IconFactory.INVOICE, "#FB923C");
            agregarSiAutorizado(navList, "servicios", "Servicios", IconFactory.SERVICES, "#38BDF8");
        } else {
            String labelCitas = AccessControl.isVeterinario() ? "Citas Pendientes" : "Citas";
            String labelConsultas = AccessControl.isVeterinario() ? "Consultas Veterinarias" : "Consultas Clínicas";

            agregarSiAutorizado(navList, "dashboard", "Inicio / Dashboard", IconFactory.DASHBOARD, "#2DD4BF");
            agregarSiAutorizado(navList, "clientes", "Clientes", IconFactory.CLIENTS, "#60A5FA");
            agregarSiAutorizado(navList, "pacientes", "Pacientes", IconFactory.PETS, "#34D399");
            agregarSiAutorizado(navList, "citas", labelCitas, IconFactory.CALENDAR, "#A78BFA");
            agregarSiAutorizado(navList, "consultas", labelConsultas, IconFactory.MEDICAL, "#F472B6");
            agregarSiAutorizado(navList, "productos", "Productos e Inventario", IconFactory.INVENTORY, "#FBBF24");
            agregarSiAutorizado(navList, "servicios", "Servicios", IconFactory.SERVICES, "#38BDF8");
            agregarSiAutorizado(navList, "facturas", "Facturación", IconFactory.INVOICE, "#FB923C");
            agregarSiAutorizado(navList, "cierre_caja", "Cierre de Caja", IconFactory.MONEY, "#34D399");
            agregarSiAutorizado(navList, "personal", "Personal y Usuarios", IconFactory.STAFF, "#94A3B8");
        }

        // --- Categoría colapsable: Mantenimiento (solo para roles autorizados) ---
        if (AccessControl.puedeVerMantenimiento()) {
            chevronHolder.getChildren().setAll(IconFactory.create(IconFactory.CHEVRON_RIGHT, 16, "#94A3B8"));
            Label lblMant = new Label("Mantenimiento");
            lblMant.getStyleClass().add("nav-item-label");

            HBox mantenimientoHeader = new HBox(8,
                    chevronHolder,
                    IconFactory.create(IconFactory.SETTINGS, 16, "#94A3B8"),
                    lblMant
            );
            mantenimientoHeader.getStyleClass().add("nav-item");
            mantenimientoHeader.setAlignment(Pos.CENTER_LEFT);
            mantenimientoHeader.setOnMouseClicked(e -> toggleMantenimiento());

            mantenimientoBox.getStyleClass().add("nav-collapsible-box");
            mantenimientoBox.setVisible(false);
            mantenimientoBox.setManaged(false);

            String[] palette = {
                "#FBBF24", "#F472B6", "#60A5FA", "#34D399", "#A78BFA", "#FB7185",
                "#38BDF8", "#2DD4BF", "#F59E0B", "#EAB308", "#22C55E", "#818CF8",
                "#FB923C", "#14B8A6", "#F97316", "#EC4899"
            };
            int idx = 0;
            for (CatalogoTipo tipo : CatalogoTipo.values()) {
                String key = "cat:" + tipo.name();
                if (AccessControl.puedeAcceder(key)) {
                    String color = palette[idx % palette.length];
                    mantenimientoBox.getChildren().add(addSubNav(key, tipo.titulo, tipo.icono, color));
                }
                idx++;
            }
            if (AccessControl.puedeAcceder("medicamentos")) {
                mantenimientoBox.getChildren().add(addSubNav("medicamentos", "Medicamentos", IconFactory.PILL, "#38BDF8"));
            }

            navList.getChildren().addAll(mantenimientoHeader, mantenimientoBox);
        }

        ScrollPane navScroll = new ScrollPane(navList);
        navScroll.setFitToWidth(true);
        navScroll.setHbarPolicy(ScrollPane.ScrollBarPolicy.NEVER);
        navScroll.getStyleClass().add("sidebar-scroll");
        VBox.setVgrow(navScroll, Priority.ALWAYS);

        // --- Footer del Sidebar fijo en la parte inferior (Perfil interactivo) ---
        Region dividerBottom = new Region();
        dividerBottom.getStyleClass().add("sidebar-divider");

        VBox sidebar = new VBox(8, brandBox, dividerTop, navScroll, dividerBottom, profileWidget);
        sidebar.getStyleClass().add("sidebar");
        sidebar.setPrefWidth(252);
        sidebar.setMinWidth(252);

        setLeft(sidebar);
        setCenter(contentContainer);
    }

    private void agregarSiAutorizado(VBox navList, String key, String text, String svgIcon, String iconColor) {
        if (AccessControl.puedeAcceder(key)) {
            navList.getChildren().add(addNav(key, text, svgIcon, iconColor));
        }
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
            if (k.equals(key)) {
                box.getStyleClass().add("nav-item-active");
            }
        });
        subNavItems.forEach((k, box) -> {
            box.getStyleClass().remove("nav-sub-item-active");
            if (k.equals(key)) {
                box.getStyleClass().add("nav-sub-item-active");
            }
        });
    }

    public void setContent(Node node) {
        contentContainer.getChildren().setAll(node);
    }

    public Map<String, HBox> getNavItems() {
        return navItems;
    }

    public Map<String, HBox> getSubNavItems() {
        return subNavItems;
    }

    public UserProfileWidget getProfileWidget() {
        return profileWidget;
    }
}
