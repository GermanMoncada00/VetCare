package com.vetcare.controller;

import com.vetcare.config.SessionManager;
import com.vetcare.dao.CatalogoDAO;
import com.vetcare.dao.CatalogoTipo;
import com.vetcare.dao.PersonalDAO;
import com.vetcare.model.CatalogoItem;
import com.vetcare.model.Empleado;
import com.vetcare.model.Usuario;
import com.vetcare.model.UsuarioSesion;
import com.vetcare.model.Veterinario;
import com.vetcare.util.AlertUtil;
import com.vetcare.util.AppIconUtil;
import com.vetcare.view.PersonalView;
import com.vetcare.view.UiComponents;
import javafx.collections.FXCollections;
import javafx.geometry.Insets;
import javafx.scene.control.ButtonBar;
import javafx.scene.control.ButtonType;
import javafx.scene.control.ComboBox;
import javafx.scene.control.Dialog;
import javafx.scene.control.PasswordField;
import javafx.scene.control.TextField;
import javafx.scene.layout.HBox;
import javafx.scene.layout.VBox;

import java.util.List;

public class PersonalController {

    private final PersonalView view;
    private final PersonalDAO dao = new PersonalDAO();
    private final CatalogoDAO catalogoDAO = new CatalogoDAO();

    public PersonalController(PersonalView view) {
        this.view = view;
        view.getBtnRefrescar().setOnAction(e -> cargarTodo());
        view.getChkInactivos().setOnAction(e -> cargarTodo());

        // Empleados
        view.getBtnNuevoEmp().setOnAction(e -> formEmpleado(null));
        view.getBtnEditarEmp().setOnAction(e -> {
            Empleado sel = view.getTblEmpleados().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección", "Selecciona un empleado para editar.");
                return;
            }
            formEmpleado(sel);
        });
        view.getBtnElimEmp().setOnAction(e -> {
            Empleado sel = view.getTblEmpleados().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección", "Selecciona un empleado para desactivar.");
                return;
            }
            UsuarioSesion actual = SessionManager.getUsuarioActual();
            if (actual != null && sel.getNumIdentidad().equals(actual.getNumIdentidadEmpleado())) {
                AlertUtil.warning("Operación no permitida", "No puedes desactivar tu propio registro de empleado mientras tienes la sesión activa.");
                return;
            }
            if (AlertUtil.confirm("Eliminado Lógico", "¿Desactivar a " + sel.getNombreCompleto() + "?")) {
                try {
                    dao.eliminarEmpleado(sel.getNumIdentidad());
                    cargarTodo();
                } catch (Exception ex) {
                    AlertUtil.sqlError("desactivar empleado", ex);
                }
            }
        });
        view.getBtnRestEmp().setOnAction(e -> {
            Empleado sel = view.getTblEmpleados().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección", "Selecciona un empleado para restaurar.");
                return;
            }
            try {
                dao.restaurarEmpleado(sel.getNumIdentidad());
                cargarTodo();
            } catch (Exception ex) {
                AlertUtil.sqlError("restaurar empleado", ex);
            }
        });

        // Veterinarios
        view.getBtnNuevoVet().setOnAction(e -> formVeterinario(null));
        view.getBtnEditarVet().setOnAction(e -> {
            Veterinario sel = view.getTblVeterinarios().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección", "Selecciona un veterinario para editar.");
                return;
            }
            formVeterinario(sel);
        });
        view.getBtnElimVet().setOnAction(e -> {
            Veterinario sel = view.getTblVeterinarios().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección", "Selecciona un veterinario para desactivar.");
                return;
            }
            if (AlertUtil.confirm("Eliminado Lógico", "¿Desactivar al veterinario " + sel.getNombreVeterinario() + "?")) {
                try {
                    dao.eliminarVeterinario(sel.getIdVeterinario());
                    cargarTodo();
                } catch (Exception ex) {
                    AlertUtil.sqlError("desactivar veterinario", ex);
                }
            }
        });
        view.getBtnRestVet().setOnAction(e -> {
            Veterinario sel = view.getTblVeterinarios().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección", "Selecciona un veterinario para restaurar.");
                return;
            }
            try {
                dao.restaurarVeterinario(sel.getIdVeterinario());
                cargarTodo();
            } catch (Exception ex) {
                AlertUtil.sqlError("restaurar veterinario", ex);
            }
        });

        // Usuarios
        view.getBtnNuevoUsr().setOnAction(e -> formUsuario(null));
        view.getBtnEditarUsr().setOnAction(e -> {
            Usuario sel = view.getTblUsuarios().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección", "Selecciona un usuario para editar.");
                return;
            }
            formUsuario(sel);
        });
        view.getBtnElimUsr().setOnAction(e -> {
            Usuario sel = view.getTblUsuarios().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección", "Selecciona un usuario para desactivar.");
                return;
            }
            UsuarioSesion actual = SessionManager.getUsuarioActual();
            if (actual != null && sel.getIdUsuario() == actual.getIdUsuario()) {
                AlertUtil.warning("Operación no permitida", "No puedes desactivar tu propio usuario con la sesión activa.");
                return;
            }
            if (AlertUtil.confirm("Eliminado Lógico", "¿Desactivar al usuario '" + sel.getNombreUsuario() + "'?")) {
                try {
                    dao.eliminarUsuario(sel.getIdUsuario());
                    cargarTodo();
                } catch (Exception ex) {
                    AlertUtil.sqlError("desactivar usuario", ex);
                }
            }
        });
        view.getBtnRestUsr().setOnAction(e -> {
            Usuario sel = view.getTblUsuarios().getSelectionModel().getSelectedItem();
            if (sel == null) {
                AlertUtil.warning("Selección", "Selecciona un usuario para restaurar.");
                return;
            }
            try {
                dao.restaurarUsuario(sel.getIdUsuario());
                cargarTodo();
            } catch (Exception ex) {
                AlertUtil.sqlError("restaurar usuario", ex);
            }
        });

        cargarTodo();
    }

    public void cargarTodo() {
        boolean inc = view.getChkInactivos().isSelected();
        try {
            view.getTblEmpleados().setItems(FXCollections.observableArrayList(dao.listarEmpleados(inc)));
            view.getTblVeterinarios().setItems(FXCollections.observableArrayList(dao.listarVeterinarios(inc)));
            view.getTblUsuarios().setItems(FXCollections.observableArrayList(dao.listarUsuarios(inc)));
        } catch (Exception ex) {
            AlertUtil.sqlError("cargar personal", ex);
        }
    }

    private void formEmpleado(Empleado existente) {
        boolean esNuevo = (existente == null);
        try {
            List<CatalogoItem> tipos = catalogoDAO.listar(CatalogoTipo.TIPO_EMPLEADO, false);
            if (tipos.isEmpty()) {
                AlertUtil.warning("Catálogo", "Registra primero un Tipo de Empleado en Mantenimiento.");
                return;
            }

            Dialog<Empleado> dlg = new Dialog<>();
            AppIconUtil.configurarDialogo(dlg);
            dlg.setTitle(esNuevo ? "Nuevo Empleado" : "Editar Empleado");
            ButtonType btnG = new ButtonType("Guardar", ButtonBar.ButtonData.OK_DONE);
            dlg.getDialogPane().getButtonTypes().addAll(btnG, ButtonType.CANCEL);

            TextField txtDni = new TextField(esNuevo ? "" : existente.getNumIdentidad());
            txtDni.setDisable(!esNuevo);
            TextField txtNom = new TextField(esNuevo ? "" : existente.getNombre());
            TextField txtApe = new TextField(esNuevo ? "" : existente.getApellido());
            TextField txtTel = new TextField(esNuevo ? "" : existente.getTelefono());
            TextField txtCor = new TextField(esNuevo ? "" : existente.getCorreo());
            ComboBox<CatalogoItem> cmbTipo = new ComboBox<>(FXCollections.observableArrayList(tipos));
            cmbTipo.setMaxWidth(Double.MAX_VALUE);
            if (esNuevo) {
                cmbTipo.getSelectionModel().selectFirst();
            } else {
                tipos.stream().filter(t -> t.getId() == existente.getIdTipoEmpleado()).findFirst().ifPresent(cmbTipo::setValue);
            }

            VBox content = new VBox(10,
                    UiComponents.labeledField("Identidad *", txtDni),
                    new HBox(10, UiComponents.labeledField("Nombre *", txtNom), UiComponents.labeledField("Apellido *", txtApe)),
                    new HBox(10, UiComponents.labeledField("Teléfono *", txtTel), UiComponents.labeledField("Correo *", txtCor)),
                    UiComponents.labeledField("Tipo de Empleado *", cmbTipo)
            );
            content.setPadding(new Insets(14));
            content.setPrefWidth(450);
            dlg.getDialogPane().setContent(content);

            dlg.setResultConverter(b -> {
                if (b == btnG) {
                    if (cmbTipo.getValue() == null) {
                        AlertUtil.warning("Campo requerido", "Selecciona un tipo de empleado.");
                        return null;
                    }
                    Empleado e = new Empleado();
                    e.setNumIdentidad(esNuevo ? txtDni.getText().trim() : existente.getNumIdentidad());
                    e.setNombre(txtNom.getText().trim());
                    e.setApellido(txtApe.getText().trim());
                    e.setTelefono(txtTel.getText().trim());
                    e.setCorreo(txtCor.getText().trim());
                    e.setIdTipoEmpleado(cmbTipo.getValue().getId());
                    return e;
                }
                return null;
            });

            dlg.showAndWait().ifPresent(e -> {
                try {
                    if (esNuevo) {
                        dao.insertarEmpleado(e);
                    } else {
                        dao.actualizarEmpleado(e);
                    }
                    cargarTodo();
                } catch (Exception ex) {
                    AlertUtil.sqlError("guardar empleado", ex);
                }
            });
        } catch (Exception ex) {
            AlertUtil.sqlError("abrir formulario de empleado", ex);
        }
    }

    private void formVeterinario(Veterinario existente) {
        boolean esNuevo = (existente == null);
        try {
            List<Empleado> empleados = dao.listarEmpleados(false);
            List<CatalogoItem> especialidades = catalogoDAO.listar(CatalogoTipo.ESPECIALIDAD, false);
            if (empleados.isEmpty() || especialidades.isEmpty()) {
                AlertUtil.warning("Datos requeridos", "Registra primero empleados y especialidades.");
                return;
            }

            Dialog<Veterinario> dlg = new Dialog<>();
            AppIconUtil.configurarDialogo(dlg);
            dlg.setTitle(esNuevo ? "Asignar Veterinario" : "Editar Veterinario");
            ButtonType btnG = new ButtonType("Guardar", ButtonBar.ButtonData.OK_DONE);
            dlg.getDialogPane().getButtonTypes().addAll(btnG, ButtonType.CANCEL);

            ComboBox<Empleado> cmbEmp = new ComboBox<>(FXCollections.observableArrayList(empleados));
            cmbEmp.setMaxWidth(Double.MAX_VALUE);
            cmbEmp.setDisable(!esNuevo);
            ComboBox<CatalogoItem> cmbEsp = new ComboBox<>(FXCollections.observableArrayList(especialidades));
            cmbEsp.setMaxWidth(Double.MAX_VALUE);
            TextField txtCol = new TextField(esNuevo || existente.getCodigoColegiado() == null ? "" : existente.getCodigoColegiado().toString());

            if (esNuevo) {
                cmbEmp.getSelectionModel().selectFirst();
                cmbEsp.getSelectionModel().selectFirst();
            } else {
                empleados.stream().filter(em -> em.getNumIdentidad().equals(existente.getNumIdentidadEmpleado())).findFirst().ifPresent(cmbEmp::setValue);
                if (cmbEmp.getValue() == null) {
                    Empleado empFallback = new Empleado();
                    empFallback.setNumIdentidad(existente.getNumIdentidadEmpleado());
                    empFallback.setNombre(existente.getNombreVeterinario());
                    empFallback.setApellido("");
                    cmbEmp.getItems().add(empFallback);
                    cmbEmp.setValue(empFallback);
                }
                especialidades.stream().filter(es -> es.getId() == existente.getIdEspecialidad()).findFirst().ifPresent(cmbEsp::setValue);
            }

            VBox content = new VBox(10,
                    UiComponents.labeledField("Empleado *", cmbEmp),
                    UiComponents.labeledField("Especialidad *", cmbEsp),
                    UiComponents.labeledField("Código de Colegiado", txtCol)
            );
            content.setPadding(new Insets(14));
            content.setPrefWidth(400);
            dlg.getDialogPane().setContent(content);

            dlg.setResultConverter(b -> {
                if (b == btnG) {
                    if (cmbEmp.getValue() == null || cmbEsp.getValue() == null) {
                        AlertUtil.warning("Campos requeridos", "Selecciona el empleado y la especialidad.");
                        return null;
                    }
                    try {
                        Veterinario v = new Veterinario();
                        if (!esNuevo) {
                            v.setIdVeterinario(existente.getIdVeterinario());
                        }
                        v.setNumIdentidadEmpleado(cmbEmp.getValue().getNumIdentidad());
                        v.setIdEspecialidad(cmbEsp.getValue().getId());
                        v.setCodigoColegiado(txtCol.getText().trim().isEmpty() ? null : Integer.parseInt(txtCol.getText().trim()));
                        return v;
                    } catch (NumberFormatException nfe) {
                        AlertUtil.warning("Formato numérico", "El código de colegiado debe ser un número entero.");
                        return null;
                    }
                }
                return null;
            });

            dlg.showAndWait().ifPresent(v -> {
                try {
                    if (esNuevo) {
                        dao.insertarVeterinario(v);
                    } else {
                        dao.actualizarVeterinario(v);
                    }
                    cargarTodo();
                } catch (Exception ex) {
                    AlertUtil.sqlError("guardar veterinario", ex);
                }
            });
        } catch (Exception ex) {
            AlertUtil.sqlError("abrir formulario de veterinario", ex);
        }
    }

    private void formUsuario(Usuario existente) {
        boolean esNuevo = (existente == null);
        try {
            List<Empleado> empleados = dao.listarEmpleados(false);
            List<CatalogoItem> roles = catalogoDAO.listar(CatalogoTipo.ROL, false);
            if (empleados.isEmpty() || roles.isEmpty()) {
                AlertUtil.warning("Datos requeridos", "Registra primero empleados y roles.");
                return;
            }

            Dialog<String[]> dlg = new Dialog<>();
            AppIconUtil.configurarDialogo(dlg);
            dlg.setTitle(esNuevo ? "Nuevo Usuario" : "Editar Usuario");
            ButtonType btnG = new ButtonType("Guardar", ButtonBar.ButtonData.OK_DONE);
            dlg.getDialogPane().getButtonTypes().addAll(btnG, ButtonType.CANCEL);

            TextField txtUser = new TextField(esNuevo ? "" : existente.getNombreUsuario());
            PasswordField txtPass = new PasswordField();
            txtPass.setPromptText("Contraseña inicial");
            ComboBox<Empleado> cmbEmp = new ComboBox<>(FXCollections.observableArrayList(empleados));
            cmbEmp.setMaxWidth(Double.MAX_VALUE);
            cmbEmp.setDisable(!esNuevo);
            ComboBox<CatalogoItem> cmbRol = new ComboBox<>(FXCollections.observableArrayList(roles));
            cmbRol.setMaxWidth(Double.MAX_VALUE);

            if (esNuevo) {
                cmbEmp.getSelectionModel().selectFirst();
                cmbRol.getSelectionModel().selectFirst();
            } else {
                empleados.stream().filter(em -> em.getNumIdentidad().equals(existente.getNumIdentidadEmpleado())).findFirst().ifPresent(cmbEmp::setValue);
                roles.stream().filter(r -> r.getId() == existente.getIdRol()).findFirst().ifPresent(cmbRol::setValue);
            }

            VBox content = new VBox(10,
                    UiComponents.labeledField("Nombre de Usuario *", txtUser),
                    UiComponents.labeledField("Rol *", cmbRol)
            );
            if (esNuevo) {
                content.getChildren().addAll(
                        UiComponents.labeledField("Contraseña *", txtPass),
                        UiComponents.labeledField("Empleado *", cmbEmp)
                );
            }
            content.setPadding(new Insets(14));
            content.setPrefWidth(400);
            dlg.getDialogPane().setContent(content);

            dlg.setResultConverter(b -> {
                if (b == btnG) {
                    String username = txtUser.getText().trim();
                    String password = txtPass.getText();
                    if (username.isEmpty()) {
                        AlertUtil.warning("Usuario requerido", "El nombre de usuario es obligatorio.");
                        return null;
                    }
                    if (cmbRol.getValue() == null) {
                        AlertUtil.warning("Rol requerido", "Selecciona un rol válido.");
                        return null;
                    }
                    if (esNuevo) {
                        if (cmbEmp.getValue() == null) {
                            AlertUtil.warning("Empleado requerido", "Selecciona un empleado activo.");
                            return null;
                        }
                        if (password.length() < 6) {
                            AlertUtil.warning("Contraseña requerida", "La contraseña inicial debe tener al menos 6 caracteres.");
                            return null;
                        }
                    }
                    return new String[]{
                        username,
                        password,
                        esNuevo ? cmbEmp.getValue().getNumIdentidad() : existente.getNumIdentidadEmpleado(),
                        String.valueOf(cmbRol.getValue().getId())
                    };
                }
                return null;
            });

            dlg.showAndWait().ifPresent(vals -> {
                try {
                    if (esNuevo) {
                        dao.insertarUsuario(vals[0], vals[1], vals[2], Integer.parseInt(vals[3]));
                    } else {
                        dao.actualizarUsuario(existente.getIdUsuario(), vals[0], Integer.parseInt(vals[3]));
                        UsuarioSesion actual = SessionManager.getUsuarioActual();
                        if (actual != null && existente.getIdUsuario() == actual.getIdUsuario()) {
                            actual.setNombreUsuario(vals[0]);
                        }
                    }
                    cargarTodo();
                } catch (Exception ex) {
                    AlertUtil.sqlError("guardar usuario", ex);
                }
            });
        } catch (Exception ex) {
            AlertUtil.sqlError("abrir formulario de usuario", ex);
        }
    }
}
