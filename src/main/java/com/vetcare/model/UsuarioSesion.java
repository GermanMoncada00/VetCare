package com.vetcare.model;

public class UsuarioSesion {

    // Campos de Identificación y Credenciales de Sesión
    private long idUsuario;
    private String nombreUsuario;
    private String contrasenaHash;

    // Campos de Perfil Personal y Vínculo Laboral
    private String nombreCompleto;
    private String correo;
    private String numIdentidadEmpleado;

    // Campos de Rol, Permisos y Vínculo Médico
    private int idRol;
    private String nombreRol;
    private Integer idVeterinario;

    public long getIdUsuario() {
        return idUsuario;
    }

    public void setIdUsuario(long idUsuario) {
        this.idUsuario = idUsuario;
    }

    public String getNombreUsuario() {
        return nombreUsuario;
    }

    public void setNombreUsuario(String nombreUsuario) {
        this.nombreUsuario = nombreUsuario;
    }

    public String getContrasenaHash() {
        return contrasenaHash;
    }

    public void setContrasenaHash(String contrasenaHash) {
        this.contrasenaHash = contrasenaHash;
    }

    public String getNombreCompleto() {
        return nombreCompleto;
    }

    public void setNombreCompleto(String nombreCompleto) {
        this.nombreCompleto = nombreCompleto;
    }

    public String getCorreo() {
        return correo;
    }

    public void setCorreo(String correo) {
        this.correo = correo;
    }

    public String getNumIdentidadEmpleado() {
        return numIdentidadEmpleado;
    }

    public void setNumIdentidadEmpleado(String numIdentidadEmpleado) {
        this.numIdentidadEmpleado = numIdentidadEmpleado;
    }

    public int getIdRol() {
        return idRol;
    }

    public void setIdRol(int idRol) {
        this.idRol = idRol;
    }

    public String getNombreRol() {
        return nombreRol;
    }

    public void setNombreRol(String nombreRol) {
        this.nombreRol = nombreRol;
    }

    public Integer getIdVeterinario() {
        return idVeterinario;
    }

    public void setIdVeterinario(Integer idVeterinario) {
        this.idVeterinario = idVeterinario;
    }
}
