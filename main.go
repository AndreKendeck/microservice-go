package main

import (
	"AndreKendeck/microservice-go/internal"
	"log"
	"time"

	"github.com/gofiber/fiber/v3"
)

func main() {

	sName, err := internal.GetEnv("SERVICE_NAME")

	if err != nil {
		panic(err)
	}

	sPort, err := internal.GetEnv("APP_PORT")

	if err != nil {
		panic(err)
	}

	app := fiber.New(fiber.Config{
		AppName: sName,
	})

	app.Get("/", func (c fiber.Ctx) error {
		return c.JSON("Ready")
	})
	app.Get("/health", func(c fiber.Ctx) error {
		return c.JSON(map[string]string{
			"status":    "UP",
			"timestamp": time.Now().Format(time.Kitchen),
		})
	})

	log.Fatal(app.Listen(":" + sPort))
}
