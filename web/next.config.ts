import type { NextConfig } from "next";

// Where uploaded listing photos are served from (lib/storage/r2.ts).
const photoHost = process.env.R2_PUBLIC_BASE_URL
  ? new URL(process.env.R2_PUBLIC_BASE_URL)
  : null;

const nextConfig: NextConfig = {
  /* config options here */
  cacheComponents: true,
  partialPrefetching: true,
  // The app shows this logo on its own maps, from another origin.
  async headers() {
    return [
      {
        source: "/mapbox-logo.png",
        headers: [{ key: "Access-Control-Allow-Origin", value: "*" }],
      },
    ];
  },
  images: {
    /*
      next/image defaults to quality 75, which is visibly soft on
      photographs with foliage and roof texture. Next 16 only allows the
      quality values listed here, so 90 (hero) and 85 (listing cards)
      have to be declared before they can be used.
    */
    qualities: [75, 85, 90],
    remotePatterns: [
      ...(photoHost ? [new URL("/**", photoHost)] : []),
      // Listing photos uploaded to Supabase Storage.
      { protocol: "https", hostname: "*.supabase.co", pathname: "/storage/v1/object/public/**" },
    ],
  },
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
