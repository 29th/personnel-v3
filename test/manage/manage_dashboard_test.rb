require "test_helper"

module Manage
  class DashboardTest < ActionDispatch::IntegrationTest
    setup do
      admin_unit = create(:unit)
      create(:permission, abbr: "manage", unit: admin_unit)
      create(:permission, abbr: "admin", unit: admin_unit)
      admin = create(:user)
      create(:assignment, user: admin, unit: admin_unit)
      create_list(:rank, 60) # each one is audited
      sign_in_as admin
    end

    test "shows 25 audits by default" do
      get manage_dashboard_url

      assert_response :success
      assert_select ".paginated_collection_contents li", 25
    end

    test "shows the chosen number of audits" do
      [5, 10, 50].each do |size|
        get manage_dashboard_url, params: {per_page: size}
        assert_select ".paginated_collection_contents li", size
      end
    end

    test "links to the other page sizes, starting from the first page" do
      get manage_dashboard_url, params: {per_page: 10, page: 3}

      links = css_select(".dashboard_per_page a").map { |link| link["href"] }
      assert_equal [5, 25, 50].map { |size| manage_dashboard_path(per_page: size) }, links
    end

    test "breaks ties between audits from the same second by id" do
      assert_queries_match(/FROM `audits` ORDER BY `audits`.`created_at` DESC, `audits`.`id` DESC/) do
        get manage_dashboard_url
      end
    end

    test "ignores page sizes that aren't offered" do
      ["1000", "7", "abc", ["10"]].each do |size|
        get manage_dashboard_url, params: {per_page: size}
        assert_response :success
        assert_select ".paginated_collection_contents li", 25
      end
    end
  end
end
