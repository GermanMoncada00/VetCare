package com.vetcare.model;

/**
 * Modelo unificado para los catálogos de Mantenimiento.
 */
public class CatalogoItem {

    private int id;
    private String nombre;
    private String descripcion;
    private boolean activo;
    private Integer fkId;
    private String fkNombre;
    private Boolean flagExtra;

    public CatalogoItem() {
    }

    public CatalogoItem(int id, String nombre) {
        this.id = id;
        this.nombre = nombre;
        this.activo = true;
    }

    public int getId() {
        return id;
    }

    public void setId(int id) {
        this.id = id;
    }

    public String getNombre() {
        return nombre;
    }

    public void setNombre(String nombre) {
        this.nombre = nombre;
    }

    public String getDescripcion() {
        return descripcion;
    }

    public void setDescripcion(String descripcion) {
        this.descripcion = descripcion;
    }

    public boolean isActivo() {
        return activo;
    }

    public void setActivo(boolean activo) {
        this.activo = activo;
    }

    public Integer getFkId() {
        return fkId;
    }

    public void setFkId(Integer fkId) {
        this.fkId = fkId;
    }

    public String getFkNombre() {
        return fkNombre;
    }

    public void setFkNombre(String fkNombre) {
        this.fkNombre = fkNombre;
    }

    public Boolean getFlagExtra() {
        return flagExtra;
    }

    public void setFlagExtra(Boolean flagExtra) {
        this.flagExtra = flagExtra;
    }

    @Override
    public String toString() {
        return nombre != null ? nombre : "";
    }
}
