package com.vetcare.model;

public class Usuario {

    // Campos de Identificación y Credenciales de Acceso
    private long idUsuario; // Se usa long para soportar un rango amplio de registros de auditoría.
    private String nombreUsuario;
    private boolean activo;

    // Campos de Vínculo con el Empleado
    private String numIdentidadEmpleado;
    private String nombreEmpleado;

    // Campos de Rol.
    private int idRol;
    private String nombreRol;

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

    public boolean isActivo() {
        return activo;
    }

    public void setActivo(boolean activo) {
        this.activo = activo;
    }

    public String getNumIdentidadEmpleado() {
        return numIdentidadEmpleado;
    }

    public void setNumIdentidadEmpleado(String numIdentidadEmpleado) {
        this.numIdentidadEmpleado = numIdentidadEmpleado;
    }

    public String getNombreEmpleado() {
        return nombreEmpleado;
    }

    public void setNombreEmpleado(String nombreEmpleado) {
        this.nombreEmpleado = nombreEmpleado;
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
}
