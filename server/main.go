// Relay en Go de la tarea 22 del M3: ver relay.go para el protocolo.
//   go run . -puerto=7777
package main

import (
	"flag"
	"log"
	"net"
)

func main() {
	puerto := flag.String("puerto", "7777", "puerto TCP donde escucha el relay")
	flag.Parse()

	escucha, err := net.Listen("tcp", ":"+*puerto)
	if err != nil {
		log.Fatalf("no se pudo escuchar en el puerto %s: %v", *puerto, err)
	}
	log.Printf("relay escuchando en el puerto %s", *puerto)

	servidor := nuevoServidorRelay()
	for {
		conn, err := escucha.Accept()
		if err != nil {
			log.Printf("error aceptando conexion: %v", err)
			continue
		}
		go servidor.atenderConexion(conn)
	}
}
