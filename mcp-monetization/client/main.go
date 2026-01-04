package main

import (
	"context"
	"flag"
	"fmt"
	"log"

	"github.com/mark3labs/mcp-go"
	"github.com/mark3labs/mcp-go-x402/client"
	"github.com/mark3labs/mcp-go/pkg/transport"
)

func main() {
	privKey := flag.String("key", "", "Private key for payment wallet")
	serverURL := flag.String("url", "http://localhost:8080", "Server URL")
	flag.Parse()

	if *privKey == "" {
		log.Fatal("Private key is required")
	}

	signer, err := x402.NewPrivateKeySigner(*privKey,
		x402.WithAcceptedPayment(x402.USDCBase),
		x402.WithMaxAmount("50000"), 
	)
	if err != nil {
		log.Fatal(err)
	}

	transport := client.NewHTTPTransport(client.HTTPTransportConfig{
		URL:    *serverURL,
		Signer: signer,
	})

	mcpClient := mcp.NewClient(transport)
	ctx := context.Background()

	if err := transport.Start(ctx); err != nil {
		log.Fatal(err)
	}
	defer transport.Close()

	fmt.Println("Calling echo tool...")
	res, _ := mcpClient.CallTool(ctx, "echo", map[string]interface{}{"message": "Hello world!"})
	fmt.Println("Result:", res.Content[0].(mcp.TextContent).Text)

	// fmt.Println("\nCalling premium joke tool (Paying 0.01 USDC)...")
	// jokeRes, err := mcpClient.CallTool(ctx, "premium_joke", nil)
	// if err != nil {
	// 	log.Fatal(err)
	// }
	// fmt.Println("Premium Joke:", jokeRes.Content[0].(mcp.TextContent).Textx)
}