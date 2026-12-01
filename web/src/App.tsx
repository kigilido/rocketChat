import { BrowserRouter, Navigate, Route, Routes } from "react-router-dom";

import SiteLayout from "@/components/SiteLayout";
import { SITE } from "@/config/site";

import Brand from "./pages/Brand";
import NotFound from "./pages/NotFound";
import Privacy from "./pages/Privacy";
import RocketChatPage from "./pages/RocketChat";
import Terms from "./pages/Terms";

/**
 * Public, login-free site for the Rocket Chat iOS application.
 * No data layer, no authentication, no analytics — every route is static
 * content that a compliance reviewer can open directly.
 */
const App = () => (
  <BrowserRouter future={{ v7_startTransition: true, v7_relativeSplatPath: true }}>
    <SiteLayout>
      <Routes>
        <Route path="/" element={<Navigate to={SITE.paths.overview} replace />} />
        <Route path={SITE.paths.overview} element={<RocketChatPage />} />
        <Route path={SITE.paths.privacy} element={<Privacy />} />
        <Route path={SITE.paths.terms} element={<Terms />} />
        {/* Internal brand kit — noindex, deliberately kept out of the nav and sitemap
            so the public compliance surface stays exactly three pages. */}
        <Route path="/brand" element={<Brand />} />
        {/* ADD ALL CUSTOM ROUTES ABOVE THE CATCH-ALL "*" ROUTE */}
        <Route path="*" element={<NotFound />} />
      </Routes>
    </SiteLayout>
  </BrowserRouter>
);

export default App;
