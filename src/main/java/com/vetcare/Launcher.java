package com.vetcare;

/**
 * Clase lanzadora sin herencia de Application para compatibilidad con ejecución
 * desde NetBeans y JARs empaquetados en JDK 25+.
 */
public final class Launcher {

    public static void main(String[] args) {
        VetCareApplication.main(args);
    }
}
