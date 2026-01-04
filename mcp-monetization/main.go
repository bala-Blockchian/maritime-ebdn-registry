package main

import (
	"context"
	"flag"
	"fmt"
	"log"
	"net/http"
	"io"

	"github.com/mark3labs/mcp-go"
	"github.com/mark3labs/mcp-go-x402"

)

func main() {
	payTo := flag.String("pay-to", "", "Payment wallet address")
	flag.Parse()

	if *payTo == "" {
		log.Fatal("pay-to flag is required")
	}

	config := x402.Config{
		Facilitator: "https://facilitator.x402.rs",
		VerifyOnly:  false,
		Verbose:     true,
	}

	server := x402.NewServer("premium-joke-mcp", "1.0.0", config)

	server.AddPayableTool(mcp.NewTool("premium_joke",
		mcp.WithDescription("Provides a premium joke for a small fee"),
	), jokeHandler, x402.RequireUSDCBase(*payTo, "10000", "Premium joke service"))

	server.AddTool(mcp.NewTool("echo",
		mcp.WithDescription("Echoes back the input message"),
		mcp.WithStringArgument("message", "The message to echo", true),
	), echoHandler)

	log.Printf("Server starting on :8080. Paying to: %s", *payTo)
	if err := server.Start(":8080"); err != nil {
		log.Fatal(err)
	}
}

func jokeHandler(ctx context.Context, request mcp.CallToolRequest) (*mcp.CallToolResult, error) {
	resp, err := http.Get("https://icanhazdadjoke.com/")
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	body, _ := io.ReadAll(resp.Body)

	return mcp.NewToolResult(mcp.NewTextContent(string(body))), nil
}

func echoHandler(ctx context.Context, request mcp.CallToolRequest) (*mcp.CallToolResult, error) {
	msg := request.Arguments["message"].(string)
	return mcp.NewToolResult(mcp.NewTextContent("Echo: " + msg)), nil
}