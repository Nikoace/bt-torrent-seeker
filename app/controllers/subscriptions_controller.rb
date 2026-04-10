class SubscriptionsController < ApplicationController
  def index
    @subscriptions = Subscription.includes(:anime).order(created_at: :desc)
  end

  def create
    @subscription = Subscription.new(subscription_params)
    @subscription.keyword ||= @subscription.anime&.title_cn.presence || @subscription.anime&.title

    if @subscription.save
      redirect_back fallback_location: subscriptions_path,
                    notice: "已订阅 #{@subscription.anime.title_cn}"
    else
      redirect_back fallback_location: root_path,
                    alert: "订阅失败：#{@subscription.errors.full_messages.join(', ')}"
    end
  end

  def update
    @subscription = Subscription.find(params[:id])
    @subscription.update!(active: params[:subscription][:active])
    redirect_to subscriptions_path, notice: "已更新订阅状态"
  end

  def destroy
    Subscription.find(params[:id]).destroy
    redirect_to subscriptions_path, notice: "已取消订阅"
  end

  private

  def subscription_params
    params.require(:subscription).permit(:anime_id, :keyword, :sub_group, :resolution, :active)
  end
end
