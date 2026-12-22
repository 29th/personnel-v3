require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    get root_url
    assert_response :success
  end

  test "public informational pages render" do
    create(:server) # /servers groups active servers by game

    %w[
      /about /about/awards /about/realism /about/ranks /about/historical
      /about/server /about/faq /about/record /about/ourhistory
      /contact /donate /servers /enlist
    ].each do |path|
      get path
      assert_response :success, "expected #{path} to render"
    end
  end

  test "scrim record links a result only when it has a write-up" do
    scrims = Rails.configuration.homepage[:scrims]
    linked, unlinked = scrims.partition { |scrim| scrim[:url] }
    assert linked.any? && unlinked.any?

    get "/about/record"
    assert_select "td a", count: linked.size
    assert_select "tr", count: scrims.size
    assert_select "td", text: unlinked.first[:title]
  end
end
