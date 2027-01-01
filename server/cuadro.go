// Framing de mensajes sobre TCP: cada mensaje va precedido por su largo en
// 4 bytes big-endian, porque TCP es un flujo de bytes sin límites de
// mensaje propios. El relay no interpreta el contenido de un cuadro: solo
// lo reenvía tal cual al otro jugador de la sala (docs/PROTOCOLO_RED.md:
// "no simula, no valida gameplay").
package main

import (
	"encoding/binary"
	"fmt"
	"io"
)

// LargoMaximoCuadro evita que un cliente malicioso o con un bug haga que el
// relay reserve memoria sin límite con un largo declarado enorme.
const LargoMaximoCuadro = 1 << 20 // 1 MiB

func leerCuadro(lector io.Reader) ([]byte, error) {
	var encabezado [4]byte
	if _, err := io.ReadFull(lector, encabezado[:]); err != nil {
		return nil, err
	}
	largo := binary.BigEndian.Uint32(encabezado[:])
	if largo > LargoMaximoCuadro {
		return nil, fmt.Errorf("cuadro de %d bytes supera el maximo de %d", largo, LargoMaximoCuadro)
	}
	datos := make([]byte, largo)
	if _, err := io.ReadFull(lector, datos); err != nil {
		return nil, err
	}
	return datos, nil
}

func escribirCuadro(escritor io.Writer, datos []byte) error {
	var encabezado [4]byte
	binary.BigEndian.PutUint32(encabezado[:], uint32(len(datos)))
	if _, err := escritor.Write(encabezado[:]); err != nil {
		return err
	}
	_, err := escritor.Write(datos)
	return err
}
