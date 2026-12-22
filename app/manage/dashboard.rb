# frozen_string_literal: true

ActiveAdmin.register_page "Dashboard" do
  menu priority: 1, label: proc { I18n.t("active_admin.dashboard") }

  content title: proc { I18n.t("active_admin.dashboard") } do
    per_page_options = [5, 10, 25, 50]
    per_page = per_page_options.find { |size| size.to_s == params[:per_page] } || 25
    audits = Audit.includes(:user, :auditable)
      .order(created_at: :desc, id: :desc) # created_at only has whole seconds
      .page(params[:page])
      .per(per_page)

    panel "Recent Activity" do
      # Links rather than paginated_collection's per_page menu, which keeps the
      # old page number when the size changes
      div class: "dashboard_per_page" do
        text_node "Rows per page:"
        per_page_options.each do |size|
          text_node " "
          text_node link_to_unless(size == per_page, size.to_s, manage_dashboard_path(per_page: size))
        end
      end

      paginated_collection(audits, download_links: false) do
        ul do
          audits.map do |audit|
            if authorized?(:show, audit.auditable)
              li do
                text_node link_to audit.user
                text_node " "
                text_node audit.action_past
                text_node " "
                text_node audit.auditable_type
                text_node " "
                text_node auto_link audit.auditable
                text_node " "
                time audit.created_at, :datetime => audit.created_at,
                  "data-controller" => "timeago"
              end
            end
          end
        end
      end
    end
  end
end
