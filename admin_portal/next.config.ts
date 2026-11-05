import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  /* config options here */
  // Allow LAN access for WebSocket HMR (e.g. 192.168.x.x)
  allowedDevOrigins: [
    "localhost:3000",
    "127.0.0.1:3000",
    "192.168.29.139:3000",
  ],
  turbopack: {
    rules: {
      "*.css": {
        loaders: ["@tailwindcss/turbopack"],
        as: "*.css",
      },
    },
  },
};

export default nextConfig;
