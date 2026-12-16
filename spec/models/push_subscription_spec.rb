# frozen_string_literal: true

RSpec.describe PushSubscription do
  def deliver(subscription)
    subscription.deliver(title: "Hi", body: "Hello", path: "/account")
  end

  def without_public_key
    web_push = Rails.configuration.x.web_push
    public_key = web_push.public_key
    web_push.public_key = nil
    yield
  ensure
    web_push.public_key = public_key
  end

  def stub_push_service(subscription, status:)
    stub_request(:post, subscription.endpoint).to_return(status:)
  end

  it { is_expected.to belong_to(:user).required }
  it { is_expected.to validate_presence_of(:endpoint) }
  it { is_expected.to validate_presence_of(:p256dh_key) }
  it { is_expected.to validate_presence_of(:auth_key) }

  it do
    create(:push_subscription)

    expect(build(:push_subscription)).to validate_uniqueness_of(:endpoint)
  end

  describe ".enabled?" do
    it "returns true when the service worker and keys are set up" do
      with_service_worker do
        expect(described_class.enabled?).to be(true)
      end
    end

    it "returns false when the service worker is off" do
      expect(described_class.enabled?).to be(false)
    end

    it "returns false when the public key is missing" do
      without_public_key do
        with_service_worker do
          expect(described_class.enabled?).to be(false)
        end
      end
    end
  end

  describe "#deliver" do
    it "sends the message to the push service" do
      subscription = create(:push_subscription)
      push_service = stub_push_service(subscription, status: 201)

      deliver(subscription)

      expect(push_service).to have_been_requested
    end

    it "destroys the subscription when it has expired" do
      subscription = create(:push_subscription)
      stub_push_service(subscription, status: 410)

      deliver(subscription)

      expect(subscription).to be_destroyed
    end

    it "destroys the subscription when the push service does not know it" do
      subscription = create(:push_subscription)
      stub_push_service(subscription, status: 404)

      deliver(subscription)

      expect(subscription).to be_destroyed
    end

    it "raises other push errors" do
      subscription = create(:push_subscription)
      stub_push_service(subscription, status: 403)

      expect { deliver(subscription) }.to raise_error(WebPush::Unauthorized)
    end
  end
end
