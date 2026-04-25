interface TagListProps {
  tags: string[];
  limit?: number;
}

export function TagList({ tags, limit }: TagListProps) {
  const visible = limit ? tags.slice(0, limit) : tags;
  const overflow = limit ? tags.length - limit : 0;

  return (
    <div className="flex flex-wrap gap-1.5">
      {visible.map((t) => (
        <span key={t} className="tag">{t}</span>
      ))}
      {overflow > 0 && (
        <span className="tag text-gray-600">+{overflow}</span>
      )}
    </div>
  );
}
