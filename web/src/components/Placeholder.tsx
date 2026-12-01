import { isPlaceholder } from "@/config/site";
import { cn } from "@/lib/utils";

interface PlaceholderProps {
  value: string;
  className?: string;
}

/**
 * Renders a configured value. While it is still an unfilled bracketed
 * placeholder it is visually flagged, so no draft site ever reads as though a
 * real business name or support address had been invented.
 */
const Placeholder = ({ value, className }: PlaceholderProps) => {
  if (!isPlaceholder(value)) {
    return <span className={className}>{value}</span>;
  }

  return (
    <span
      className={cn(
        "inline-flex items-center rounded-md border border-dashed border-placeholder/60 bg-placeholder/10 px-2 py-0.5",
        "font-mono-ui text-[0.85em] font-medium tracking-tight text-placeholder",
        className,
      )}
      title="Awaiting the value you provide before deployment"
    >
      {value}
    </span>
  );
};

export default Placeholder;
