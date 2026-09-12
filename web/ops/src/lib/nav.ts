/// The ops console's information architecture.
///
/// One admin role sees all of this. A `permissions` field exists on the
/// profile so a finance-only or support-only admin becomes a filter over this
/// list later, rather than a restructure.
export type NavItem = {
  href: string;
  label: string;
  description: string;
};

export type NavSection = {
  title: string;
  items: NavItem[];
};

export const NAV: NavSection[] = [
  {
    title: "Operate",
    items: [
      {
        href: "/live",
        label: "Command centre",
        description:
          "Every active job on one map, colour-coded, with SLA breach flags.",
      },
      {
        href: "/bookings",
        label: "Bookings",
        description:
          "Search, filter, and the full event timeline for any booking.",
      },
      {
        href: "/dispatch",
        label: "Dispatch",
        description:
          "Watch the offer chain, force-assign, broadcast to a zone.",
      },
      {
        href: "/support",
        label: "Support",
        description: "Ticket inbox, threaded per booking.",
      },
    ],
  },
  {
    title: "Supply",
    items: [
      {
        href: "/washers",
        label: "Washers",
        description:
          "Applications, document review, performance, block and unblock.",
      },
      {
        href: "/roster",
        label: "Roster",
        description: "Shifts and availability against demand.",
      },
      {
        href: "/customers",
        label: "Customers",
        description: "History, wallet adjustments, no-show record.",
      },
    ],
  },
  {
    title: "Catalogue",
    items: [
      {
        href: "/services",
        label: "Services & pricing",
        description: "The price matrix across every vehicle class.",
      },
      {
        href: "/zones",
        label: "Zones & slots",
        description:
          "Draw service areas, set surge windows, plan slot capacity.",
      },
      {
        href: "/marketing",
        label: "Coupons & campaigns",
        description: "Redemption stats and push composition.",
      },
    ],
  },
  {
    title: "Money",
    items: [
      {
        href: "/collections",
        label: "Collections",
        description: "Daily takings, online against cash.",
      },
      {
        href: "/refunds",
        label: "Refunds",
        description: "The refund queue and its failures.",
      },
      {
        href: "/cod",
        label: "Cash reconciliation",
        description:
          "What each washer collected against what they have handed over.",
      },
      {
        href: "/payouts",
        label: "Payouts",
        description: "Weekly runs, withholding, and UTRs.",
      },
    ],
  },
  {
    title: "System",
    items: [
      {
        href: "/analytics",
        label: "Analytics",
        description: "Funnel drop-off, repeat rate, zone demand.",
      },
      {
        href: "/config",
        label: "Configuration",
        description:
          "Feature flags, policy values and kill switches. Every change audited.",
      },
      {
        href: "/audit",
        label: "Audit log",
        description: "Who changed what, with a before and after diff.",
      },
    ],
  },
];
