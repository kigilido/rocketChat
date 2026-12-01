import { useEffect } from "react";

interface SeoProps {
  title: string;
  description: string;
  canonical: string;
  /** Keeps a page out of search results. The three public pages never set this. */
  noindex?: boolean;
}

const setMeta = (selector: string, attr: "name" | "property", key: string, content: string): void => {
  let element = document.head.querySelector<HTMLMetaElement>(selector);
  if (!element) {
    element = document.createElement("meta");
    element.setAttribute(attr, key);
    document.head.appendChild(element);
  }
  element.setAttribute("content", content);
};

/**
 * Applies per-page document title, description, canonical URL and social tags.
 * Keeps every page individually shareable and indexable.
 */
const Seo = ({ title, description, canonical, noindex = false }: SeoProps) => {
  useEffect(() => {
    document.title = title;

    setMeta('meta[name="robots"]', "name", "robots", noindex ? "noindex, nofollow" : "index, follow");

    setMeta('meta[name="description"]', "name", "description", description);
    setMeta('meta[property="og:title"]', "property", "og:title", title);
    setMeta('meta[property="og:description"]', "property", "og:description", description);
    setMeta('meta[property="og:url"]', "property", "og:url", canonical);
    setMeta('meta[property="og:type"]', "property", "og:type", "website");
    setMeta('meta[name="twitter:card"]', "name", "twitter:card", "summary");
    setMeta('meta[name="twitter:title"]', "name", "twitter:title", title);
    setMeta('meta[name="twitter:description"]', "name", "twitter:description", description);

    let link = document.head.querySelector<HTMLLinkElement>('link[rel="canonical"]');
    if (!link) {
      link = document.createElement("link");
      link.setAttribute("rel", "canonical");
      document.head.appendChild(link);
    }
    link.setAttribute("href", canonical);
  }, [title, description, canonical, noindex]);

  return null;
};

export default Seo;
