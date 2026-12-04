package com.vetcare.controller;

import com.vetcare.config.SessionManager;
import com.vetcare.dao.CatalogoTipo;
import com.vetcare.model.UsuarioSesion;
import com.vetcare.util.AlertUtil;
import com.vetcare.view.CatalogoView;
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
import com.vetcare.view.ServicioView;

public class MainLayoutController {

    private final MainLayoutView view;
    private final Runnable onLogout;

    public MainLayoutController(MainLayoutView view, Runnable onLogout) {
        this.view = view;
        this.onLogout = onLogout;

        UsuarioSesion u = SessionManager.getUsuarioActual();
        if (u != null) {
            view.getLblUsuarioNombre().setText(u.getNombreCompleto());
            view.getLblUsuarioRol().setText(u.getNombreRol().toUpperCase());
        }

        bindNavigation();
        navegar("dashboard");
    }

    private void bindNavigation() {
        view.getNavItems().forEach((key, box) -> box.setOnMouseClicked(e -> navegar(key)));
        view.getSubNavItems().forEach((key, box) -> box.setOnMouseClicked(e -> navegar(key)));

        view.getBtnCerrarSesion().setOnMouseClicked(e -> {
            if (AlertUtil.confirm("Cerrar Sesión", "¿Deseas cerrar la sesión actual?")) {
                SessionManager.cerrarSesion();
                onLogout.run();
            }
        });
    }

    private void navegar(String key) {
        view.setActiveKey(key);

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
                PacienteView v = new PacienteView();
                new PacienteController(v);
                view.setContent(v);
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
                new FacturaController(v);
                view.setContent(v);
            }
            case "personal" -> {
                PersonalView v = new PersonalView();
                new PersonalController(v);
                view.setContent(v);
            }
            case "medicamentos" -> {
                MedicamentoView v = new MedicamentoView();
                new MedicamentoController(v);
                view.setContent(v);
            }
            default -> {
                DashboardView dash = new DashboardView();
                new DashboardController(dash);
                view.setContent(dash);
            }
        }
    }
}
