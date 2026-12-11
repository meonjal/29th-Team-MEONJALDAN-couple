import { setApiBaseUrl } from '@couple/api-client';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { Stack } from 'expo-router';
import { useState } from 'react';

setApiBaseUrl(process.env.EXPO_PUBLIC_API_URL ?? 'http://localhost:3000');

export default function RootLayout() {
  const [queryClient] = useState(() => new QueryClient());
  return (
    <QueryClientProvider client={queryClient}>
      <Stack />
    </QueryClientProvider>
  );
}
