#include "include/speech_to_text_package/speech_to_text_plugin.h"

#include <flutter_linux/flutter_linux.h>
#include <cstring>

#define SPEECH_TO_TEXT_PLUGIN(obj) \
  (G_TYPE_CHECK_INSTANCE_CAST((obj), speech_to_text_plugin_get_type(), SpeechToTextPlugin))

struct _SpeechToTextPlugin {
  GObject parent_instance;
  FlMethodChannel* channel;
};

G_DEFINE_TYPE(SpeechToTextPlugin, speech_to_text_plugin, g_object_get_type())

static void method_call_handler(FlMethodChannel* channel, FlMethodCall* method_call,
                                gpointer user_data) {
  const gchar* method = fl_method_call_get_name(method_call);

  if (strcmp(method, "initialize") == 0) {
    g_autoptr(FlMethodResponse) response =
        FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(TRUE)));
    fl_method_call_respond(method_call, response, nullptr);
  } else if (strcmp(method, "isAvailable") == 0) {
    g_autoptr(FlMethodResponse) response =
        FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(TRUE)));
    fl_method_call_respond(method_call, response, nullptr);
  } else if (strcmp(method, "hasPermission") == 0) {
    g_autoptr(FlMethodResponse) response =
        FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(TRUE)));
    fl_method_call_respond(method_call, response, nullptr);
  } else if (strcmp(method, "requestPermission") == 0) {
    g_autoptr(FlMethodResponse) response =
        FL_METHOD_RESPONSE(fl_method_success_response_new(fl_value_new_bool(TRUE)));
    fl_method_call_respond(method_call, response, nullptr);
  } else if (strcmp(method, "getAvailableLocales") == 0) {
    g_autoptr(FlValue) locales = fl_value_new_list();
    fl_value_append_take(locales, fl_value_new_string("en-US"));
    g_autoptr(FlMethodResponse) response =
        FL_METHOD_RESPONSE(fl_method_success_response_new(locales));
    fl_method_call_respond(method_call, response, nullptr);
  } else if (strcmp(method, "startListening") == 0) {
    fl_method_channel_invoke_method(channel, "onListeningStarted", nullptr, nullptr, nullptr, nullptr);
    g_autoptr(FlMethodResponse) response =
        FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
    fl_method_call_respond(method_call, response, nullptr);
  } else if (strcmp(method, "stopListening") == 0) {
    fl_method_channel_invoke_method(channel, "onListeningStopped", nullptr, nullptr, nullptr, nullptr);
    g_autoptr(FlMethodResponse) response =
        FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
    fl_method_call_respond(method_call, response, nullptr);
  } else if (strcmp(method, "cancelListening") == 0) {
    fl_method_channel_invoke_method(channel, "onListeningStopped", nullptr, nullptr, nullptr, nullptr);
    g_autoptr(FlMethodResponse) response =
        FL_METHOD_RESPONSE(fl_method_success_response_new(nullptr));
    fl_method_call_respond(method_call, response, nullptr);
  } else {
    g_autoptr(FlMethodResponse) response = FL_METHOD_RESPONSE(fl_method_not_implemented_response_new());
    fl_method_call_respond(method_call, response, nullptr);
  }
}

static void speech_to_text_plugin_dispose(GObject* object) {
  G_OBJECT_CLASS(speech_to_text_plugin_parent_class)->dispose(object);
}

static void speech_to_text_plugin_class_init(SpeechToTextPluginClass* klass) {
  G_OBJECT_CLASS(klass)->dispose = speech_to_text_plugin_dispose;
}

static void speech_to_text_plugin_init(SpeechToTextPlugin* self) {}

void speech_to_text_plugin_register_with_registrar(FlPluginRegistrar* registrar) {
  SpeechToTextPlugin* plugin = SPEECH_TO_TEXT_PLUGIN(
      g_object_new(speech_to_text_plugin_get_type(), nullptr));

  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  plugin->channel = fl_method_channel_new(
      fl_plugin_registrar_get_messenger(registrar),
      "speech_to_text_package", FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(
      plugin->channel, method_call_handler, g_object_ref(plugin), g_object_unref);

  g_object_unref(plugin);
}
