package com.example.expense_tracker

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider

class SpendoraWidgetProvider : HomeWidgetProvider() {

    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        val manager = AppWidgetManager.getInstance(context)
        val ids = manager.getAppWidgetIds(
            ComponentName(context, SpendoraWidgetProvider::class.java),
        )
        if (ids.isNotEmpty()) {
            onUpdate(context, manager, ids, HomeWidgetPlugin.getData(context))
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val prefs = HomeWidgetPlugin.getData(context)
        val scopeName = prefs.getString("scope_name", null)
            ?: widgetData.getString("scope_name", "ALL ACCOUNTS")
            ?: "ALL ACCOUNTS"
        val balanceText = prefs.getString("balance_text", null)
            ?: widgetData.getString("balance_text", "₹0")
            ?: "₹0"
        val spentText = prefs.getString("spent_text", null)
            ?: widgetData.getString("spent_text", "Spent: ₹0")
            ?: "Spent: ₹0"

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.spendora_widget).apply {
                setTextViewText(R.id.widget_scope, scopeName.uppercase())
                setTextViewText(R.id.widget_balance, balanceText)
                setTextViewText(R.id.widget_spent_month, spentText)

                val openAppIntent: PendingIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("spendora://widget/open"),
                )
                setOnClickPendingIntent(R.id.widget_root, openAppIntent)

                val spentIntent: PendingIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("spendora://widget/spent"),
                )
                setOnClickPendingIntent(R.id.widget_btn_spent, spentIntent)

                val receiveIntent: PendingIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("spendora://widget/receive"),
                )
                setOnClickPendingIntent(R.id.widget_btn_receive, receiveIntent)

                val moveIntent: PendingIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("spendora://widget/move"),
                )
                setOnClickPendingIntent(R.id.widget_btn_move, moveIntent)
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}