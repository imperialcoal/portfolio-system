interface Props { message?: string }

export function NotFound({ message = "Page not found." }: Props) {
  return (
    <div className="min-h-screen flex items-center justify-center">
      <p className="text-sm text-gray-600">{message}</p>
    </div>
  );
}
