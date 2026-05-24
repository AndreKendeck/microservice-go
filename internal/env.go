package internal

import (
	"errors"
	"os"
)

func GetEnv(k string) (string, error) {
	_, exists := os.LookupEnv(k)
	if !exists {
		return "", errors.New("Unable to find env value " + k + " in settings")
	}
	v := os.Getenv(k)
	return v, nil
}
