from django.db import connection
from django.http import HttpResponse, JsonResponse
from django.urls import path


def home(request):
    return HttpResponse("Hello from Django on EKS!")


def health(request):
    return JsonResponse({"status": "ok"})


def db_check(request):
    try:
        with connection.cursor() as cursor:
            cursor.execute("SELECT 1")
        return JsonResponse({"db": "ok"})
    except Exception as e:
        return JsonResponse({"db": "error", "detail": str(e)}, status=500)


urlpatterns = [
    path("", home),
    path("health/", health),
    path("db/", db_check),
]
