require "test_helper"

class ReverseProxyControllerTest < ActionDispatch::IntegrationTest
  test "legacy paths are redirected to add a trailing slash" do
    get "/bans"

    assert_response :moved_permanently
    assert_match %r{/bans/$}, response.location
  end

  test "legacy routes redirect without requiring authentication" do
    get "/bans/"

    assert_response :redirect
    assert_match %r{\Ahttps://forums\.29th\.org/c/.*ban-disputes}, response.location
  end
end
