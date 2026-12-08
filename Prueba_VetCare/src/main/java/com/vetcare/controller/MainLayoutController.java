package com.vetcare.controller;

import com.vetcare.config.AccessControl;
import com.vetcare.dao.CatalogoTipo;
import com.vetcare.view.CatalogoView;
import com.vetcare.view.CierreCajaView;
import com.vetcare.view.CitaView;
import com.vetcare.view.ClienteView;
import com.vetcare.view.ConsultaView;
import com.vetcare.view.DashboardView;
import com.vetcare.view.FacturaView;
import com.vetcare.view.MainLayoutView;
import com.vetcare.view.MedicamentoView;
import com.vetcare.view.PacienteView;
import com.vetcare.view.PersonalView;
import com.vetcare.view.ProductoView;
import com.vetcare.view.RazaView;
import com.vetcare.view.ServicioView;
import javafx.geometry.Insets;
import javafx.scene.Node;
import javafx.scene.control.Tab;
import javafx.scene.control.TabPane;
import javafx.scene.layout.Priority;
import javafx.scene.layout.VBox;

public class MainLayoutController {

    private final MainLayoutView view;
    private String rutaActual;

    public MainLayoutController(MainLayoutView view, Runnable onLogout) {
        this.view = view;
        new PerfilController(view.getProfileWidget(), onLogout, this::onPerfilActualizado);

        bindNavigation();
        navegar(AccessControl.getRutaInicial());
    }

    private void onPerfilActualizado() {
        if ("dashboard".equals(rutaActual) && AccessControl.puedeAcceder("dashboard")) {
            navegar("dashboard");
        } else if ("citas".equals(rutaActual) && AccessControl.puedeAcceder("citas")) {
            navegar("citas");
        }
    }

    private void bindNavigation() {
        view.getNavItems().forEach((key, box) -> box.setOnMouseClicked(e -> navegar(key)));
        view.getSubNavItems().forEach((key, box) -> box.setOnMouseClicked(e -> navegar(key)));
    }

    public void navegar(String key) {
        if (!AccessControl.verificarAccesoConAlerta(key)) {
            return;
        }

        this.rutaActual = key;
        view.getProfileWidget().cerrarMenu();
        // Si el recepcionista abre Cierre de Caja desde Facturación, mantiene resaltado Facturación
        String activeNavKey = ("cierre_caja".equals(key) && AccessControl.isRecepcionista()) ? "facturas" : key;
        view.setActiveKey(activeNavKey);

        if ("cat:RAZA".equals(key)) {
            RazaView rv = new RazaView();
            new RazaController(rv);
            view.setContent(rv);
            return;
        }

        if (key.startsWith("cat:")) {
            CatalogoTipo tipo = CatalogoTipo.valueOf(key.substring(4));
            CatalogoView catView = new CatalogoView(tipo);
            new CatalogoController(catView);
            view.setContent(catView);
            return;
        }

        switch (key) {
            case "dashboard" -> {
                DashboardView dash = new DashboardView();
                new DashboardController(dash);
                view.setContent(dash);
            }
            case "clientes" -> {
                ClienteView v = new ClienteView();
                new ClienteController(v);
                view.setContent(v);
            }
            case "pacientes" -> {
                if (AccessControl.isRecepcionista()) {
                    PacienteView pv = new PacienteView();
                    pv.setPadding(new Insets(16, 18, 16, 18));
                    new PacienteController(pv);

                    ClienteView cv = new ClienteView();
                    cv.setPadding(new Insets(16, 18, 16, 18));
                    new ClienteController(cv);

                    view.setContent(crearContenedorPestanas(
                            crearPestana("Mascotas (Pacientes)", pv),
                            crearPestana("Clientes / Propietarios", cv)
                    ));
                } else {
                    PacienteView v = new PacienteView();
                    new PacienteController(v);
                    view.setContent(v);
                }
            }
            case "citas" -> {
                CitaView v = new CitaView();
                new CitaController(v);
                view.setContent(v);
            }
            case "consultas" -> {
                ConsultaView v = new ConsultaView();
                new ConsultaController(v);
                view.setContent(v);
            }
            case "productos" -> {
                ProductoView v = new ProductoView();
                new ProductoController(v);
                view.setContent(v);
            }
            case "servicios" -> {
                ServicioView v = new ServicioView();
                new ServicioController(v);
                view.setContent(v);
            }
            case "facturas" -> {
                FacturaView v = new FacturaView();
                Runnable abrirCaja = AccessControl.puedeAcceder("cierre_caja") ? () -> navegar("cierre_caja") : null;
                new FacturaController(v, abrirCaja);
                view.setContent(v);
            }
            case "cierre_caja" -> {
                CierreCajaView v = new CierreCajaView();
                new CierreCajaController(v);
                view.setContent(v);
            }
            case "personal" -> {
                PersonalView v = new PersonalView();
                new PersonalController(v);
                view.setContent(v);
            }
            case "medicamentos" -> {
                if (AccessControl.isRecepcionista()) {
                    MedicamentoView mv = new MedicamentoView();
                    mv.setPadding(new Insets(16, 18, 16, 18));
                    new MedicamentoController(mv);

                    ProductoView pv = new ProductoView();
                    pv.setPadding(new Insets(16, 18, 16, 18));
                    new ProductoController(pv);

                    view.setContent(crearContenedorPestanas(
                            crearPestana("Catálogo de Medicamentos", mv),
                            crearPestana("Precios y Existencias", pv)
                    ));
                } else {
                    MedicamentoView v = new MedicamentoView();
                    new MedicamentoController(v);
                    view.setContent(v);
                }
            }
            default -> {
                String fallback = AccessControl.getRutaInicial();
                if (!fallback.equals(key)) {
                    navegar(fallback);
                }
            }
        }
    }

    private Tab crearPestana(String titulo, Node contenido) {
        Tab tab = new Tab(titulo, contenido);
        tab.setClosable(false);
        return tab;
    }

    private VBox crearContenedorPestanas(Tab... tabs) {
        TabPane tabPane = new TabPane(tabs);
        tabPane.setTabClosingPolicy(TabPane.TabClosingPolicy.UNAVAILABLE);
        VBox.setVgrow(tabPane, Priority.ALWAYS);

        VBox wrapper = new VBox(tabPane);
        wrapper.setPadding(new Insets(14, 18, 14, 18));
        wrapper.getStyleClass().add("content-area");
        return wrapper;
    }
}
