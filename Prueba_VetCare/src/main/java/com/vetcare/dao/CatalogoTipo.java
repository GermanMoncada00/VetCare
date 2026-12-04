package com.vetcare.dao;

import com.vetcare.util.IconFactory;

/**
 * Definición declarativa de todos los catálogos de Mantenimiento y sus
 * procedimientos almacenados correspondientes en la BD vetcare.
 */
public enum CatalogoTipo {

    ESPECIE(
            "Especies", "Catálogo de especies animales", IconFactory.PETS,
            "sp_especie", "id_especie", "nombre_especie", null, "activo",
            "Nombre de la especie", null, false, null, null, null
    ),
    RAZA(
            "Razas", "Razas asociadas a cada especie", IconFactory.PETS,
            "sp_raza", "id_raza", "nombre_raza", null, "activo",
            "Nombre de la raza", null, false, "id_especie", "nombre_especie", "Especie"
    ),
    SEXO(
            "Sexos", "Catálogo de sexo biológico", IconFactory.TAG,
            "sp_sexo", "id_sexo", "nombre_sexo", null, "activo",
            "Nombre del sexo", null, false, null, null, null
    ),
    COLOR(
            "Colores", "Catálogo de colores de pelaje", IconFactory.TAG,
            "sp_color", "id_color", "nombre_color", null, "activo",
            "Nombre del color", null, false, null, null, null
    ),
    ESTADO_ESTERILIZACION(
            "Esterilización", "Estados de esterilización", IconFactory.MEDICAL,
            "sp_estado_esterilizacion", "id_estado_esterilizacion", "nombre_estado_esterilizacion", null, "activo",
            "Estado de esterilización", null, false, null, null, null
    ),
    ESTADO_PACIENTE(
            "Estado Paciente", "Estados clínicos del paciente", IconFactory.MEDICAL,
            "sp_estado_paciente", "id_estado_paciente", "nombre_estado_paciente", null, "activo",
            "Nombre del estado", null, false, null, null, null
    ),
    ESTADO_CITA(
            "Estado Cita", "Estados del ciclo de vida de las citas", IconFactory.CALENDAR,
            "sp_estado_cita", "id_estado_cita", "nombre_estado", null, "activo",
            "Nombre del estado", null, true, null, null, null
    ),
    ESPECIALIDAD(
            "Especialidades", "Especialidades médicas veterinarias", IconFactory.MEDICAL,
            "sp_especialidad", "id_especialidad", "nombre_especialidad", "descripcion_especialidad", "activo",
            "Nombre de especialidad", "Descripción", false, null, null, null
    ),
    TIPO_EMPLEADO(
            "Tipo Empleado", "Clasificación de puestos del personal", IconFactory.STAFF,
            "sp_tipo_empleado", "id_tipo_empleado", "nombre_tipo_empleado", null, "activo",
            "Nombre del puesto", null, false, null, null, null
    ),
    ROL(
            "Roles", "Roles de acceso del sistema", IconFactory.KEY,
            "sp_rol", "id_rol", "nombre", "descripcion_rol", "activo",
            "Nombre del rol", "Descripción", false, null, null, null
    ),
    METODO_PAGO(
            "Métodos de Pago", "Formas de pago aceptadas en caja", IconFactory.MONEY,
            "sp_metodo_pago", "id_metodo_pago", "nombre_metodo", null, "activo",
            "Método de pago", null, false, null, null, null
    ),
    ESTADO_FACTURA(
            "Estado Factura", "Estados de comprobantes de facturación", IconFactory.INVOICE,
            "sp_estado_factura", "id_estado_factura", "descripcion_estado", null, "activo",
            "Descripción del estado", null, false, null, null, null
    ),
    TIPO_ITEM(
            "Tipo de Ítem", "Tipos de líneas en facturación", IconFactory.LIST,
            "sp_tipo_item", "id_tipo_item", "item_descripcion", null, "activo",
            "Descripción del tipo", null, false, null, null, null
    ),
    CATEGORIA_PRODUCTO(
            "Categoría Producto", "Categorías de inventario y tienda", IconFactory.TAG,
            "sp_categoria_producto", "id_categoria_producto", "nombre_categoria", "descripcion", "estado",
            "Nombre de categoría", "Descripción", false, null, null, null
    ),
    PROVEEDOR(
            "Proveedores", "Proveedores de productos e insumos", IconFactory.TRUCK,
            "sp_proveedor", "id_proveedor", "nombre_proveedor", "numero_proveedor", "activo",
            "Nombre del proveedor", "Teléfono / Contacto", false, null, null, null
    ),
    VACUNA(
            "Vacunas", "Catálogo de vacunas veterinarias", IconFactory.PILL,
            "sp_vacuna", "id_vacuna", "nombre_vacuna", "descripcion", "activo",
            "Nombre de la vacuna", "Descripción", false, null, null, null
    );

    public final String titulo;
    public final String subtitulo;
    public final String icono;
    public final String spPrefix;
    public final String colId;
    public final String colNombre;
    public final String colDescripcion;
    public final String colActivo;
    public final String labelNombre;
    public final String labelDescripcion;
    public final boolean tieneBloqueaHorario;
    public final String colFkId;
    public final String colFkNombre;
    public final String labelFk;

    CatalogoTipo(String titulo, String subtitulo, String icono,
                 String spPrefix, String colId, String colNombre, String colDescripcion, String colActivo,
                 String labelNombre, String labelDescripcion, boolean tieneBloqueaHorario,
                 String colFkId, String colFkNombre, String labelFk) {
        this.titulo = titulo;
        this.subtitulo = subtitulo;
        this.icono = icono;
        this.spPrefix = spPrefix;
        this.colId = colId;
        this.colNombre = colNombre;
        this.colDescripcion = colDescripcion;
        this.colActivo = colActivo;
        this.labelNombre = labelNombre;
        this.labelDescripcion = labelDescripcion;
        this.tieneBloqueaHorario = tieneBloqueaHorario;
        this.colFkId = colFkId;
        this.colFkNombre = colFkNombre;
        this.labelFk = labelFk;
    }

    public boolean tieneDescripcion() {
        return colDescripcion != null;
    }

    public boolean tieneFk() {
        return colFkId != null;
    }
}
