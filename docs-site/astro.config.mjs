import { defineConfig } from 'astro/config';
import starlight from '@astrojs/starlight';

export default defineConfig({
  integrations: [
    starlight({
      title: 'Rails SaaS Kit',
      description: 'A secure, extensible multi-tenant SaaS foundation for Ruby on Rails.',
      sidebar: [
        { label: 'Overview', slug: '' },
        { label: 'Quickstart', slug: 'quickstart' },
        { label: 'Architecture', slug: 'architecture' },
        { label: 'Tenancy & Authorization', slug: 'tenancy' },
        { label: 'Authentication & MFA', slug: 'authentication' },
        { label: 'Billing & Quotas', slug: 'billing' },
        { label: 'Jobs & Storage', slug: 'jobs-storage' },
        { label: 'API', slug: 'api' },
        { label: 'Generators', slug: 'generators' },
        { label: 'Extension Guide', slug: 'extension-guide' },
        { label: 'TenantGuard', slug: 'tenantguard' },
        { label: 'Benchmarks', slug: 'benchmarks' },
        { label: 'Security Limitations', slug: 'security' },
        { label: 'Deployment', slug: 'deployment' },
        { label: 'Backups & Restore', slug: 'backups' },
        { label: 'Troubleshooting', slug: 'troubleshooting' },
        { label: 'Contributing & Upgrades', slug: 'contributing' },
      ],
    }),
  ],
});
