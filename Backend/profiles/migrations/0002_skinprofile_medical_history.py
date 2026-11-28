from django.db import migrations, models


class Migration(migrations.Migration):
    dependencies = [
        ("profiles", "0001_initial"),
    ]

    operations = [
        migrations.AddField(
            model_name="skinprofile",
            name="allergies",
            field=models.JSONField(blank=True, default=list),
        ),
        migrations.AddField(
            model_name="skinprofile",
            name="current_medications",
            field=models.TextField(blank=True),
        ),
        migrations.AddField(
            model_name="skinprofile",
            name="is_pregnant",
            field=models.BooleanField(default=False),
        ),
        migrations.AddField(
            model_name="skinprofile",
            name="is_breastfeeding",
            field=models.BooleanField(default=False),
        ),
        migrations.AddField(
            model_name="skinprofile",
            name="additional_notes",
            field=models.TextField(blank=True),
        ),
    ]
